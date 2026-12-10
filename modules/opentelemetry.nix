{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
with types;
let
  cfg = config.telemetry.opentelemetry;
in
{
  options.telemetry.opentelemetry = {
    receiver.endpoint = mkOption {
      type = nullOr str;
      default = null;
      example = "0.0.0.0:4317";
      description = "endpoint to receive the opentelementry collector data from other collectors";
    };
    exporter.endpoints = mkOption {
      type = attrsOf str;
      default = { };
      example = {
        primary = "100.0.0.1:4317";
        backup = "100.0.0.2:4317";
      };
      description = ''
        Named OTLP/gRPC endpoints to ship telemetry to.
        Each attribute becomes a separate `otlp/<name>` exporter so the
        collector can fan out to one or more downstream collectors
        simultaneously.
      '';
    };
    exporter.debug = mkOption {
      type = nullOr (enum [
        "logs"
        "metrics"
      ]);
      default = null;
      description = "enable debug exporter.";
    };
  };

  config = mkMerge [

    # enable opentelemetry collector
    # ------------------------------
    (mkIf (config.telemetry.enable && config.telemetry.pipelines.anyComplete) {
      services.opentelemetry-collector = {
        enable = mkDefault true;
        package = mkDefault pkgs.opentelemetry-collector-contrib;
      };

      # cloud-init sets the host name at boot. Start the collector after it,
      # so `resourcedetection/system` reads the final host name at its first
      # detection. This is ordering only: the collector also starts when
      # cloud-init fails.
      systemd.services.opentelemetry-collector.after = mkIf config.services.cloud-init.enable [
        "cloud-init.service"
      ];

      # some handy scripts
      # todo : use a nice yaml viewer here
      environment.systemPackages = [
        (pkgs.writers.writeBashBin "opentelemetry-show-config" ''
          cat $(systemctl cat opentelemetry-collector | grep -oP '(?<=--config=file:)\S+')
        '')
      ];
    })

    # add default tags processors
    # ---------------------------
    (mkIf (config.telemetry.enable && config.telemetry.pipelines.anyComplete) {

      services.opentelemetry-collector.settings = {

        processors = {

          # https://github.com/open-telemetry/opentelemetry-collector-contrib/blob/main/processor/resourcedetectionprocessor/README.md
          "resourcedetection/system" = {
            detectors = [ "system" ];
            override = false;
            system.hostname_sources = [ "os" ];
            # The processor reads the host name of the running system, not
            # `networking.hostName`. That option is empty when a tool like
            # cloud-init sets the host name at boot. Such a tool can set the
            # host name after the collector starts. Thus the processor reads
            # the host name again at this interval.
            refresh_interval = mkDefault "1m";
          };

          # copy the systemd `unit` log attribute (set by alloy's relabel rules)
          # onto the resource as `service.name`, so Loki promotes it to the
          # `service_name` stream label (service.name is one of Loki's default
          # OTLP index labels). This lets logs be filtered by service_name
          # instead of all collapsing to Loki's "unknown_service" fallback.
          # See: https://grafana.com/docs/loki/latest/get-started/labels/
          "transform/service_name" = {
            log_statements = [
              {
                context = "log";
                statements = [
                  ''set(attributes["service.name"], attributes["unit"]) where attributes["unit"] != nil''
                  # strip common systemd unit suffixes for a clean service name
                  # (grafana.service -> grafana, session.scope -> session)
                  ''replace_pattern(attributes["service.name"], "\\.(service|socket|timer|target|scope|mount|swap|slice|automount|device)$", "") where attributes["service.name"] != nil''
                ];
              }
            ];
          };

          # The loki receiver puts every stream of a push request under a single
          # ResourceLogs, so a resource attribute can only describe one service.
          # groupbyattrs splits the records back out: it moves the `service.name`
          # log attribute onto the Resource (one ResourceLogs per distinct
          # service) so each service gets its own stream in Loki.
          # https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/processor/groupbyattrsprocessor
          "groupbyattrs/service" = {
            keys = [ "service.name" ];
          };

          # Copy the resource attribute `host.name` to the data point
          # attribute `host_name`. The prometheus exporter turns data point
          # attributes into labels, but not resource attributes.
          # A data point that already carries `host_name` keeps it, and
          # `resourcedetection/system` keeps an existing `host.name`. Thus
          # forwarded metrics keep the host name of their origin.
          # https://github.com/open-telemetry/opentelemetry-collector-contrib/blob/main/processor/transformprocessor/README.md
          "transform/host_name" = {
            metric_statements = [
              {
                context = "datapoint";
                statements = [
                  ''set(attributes["host_name"], resource.attributes["host.name"]) where attributes["host_name"] == nil''
                ];
              }
            ];
          };
        };
      };
    })
    # wire metrics processors (only when both a source and sink exist, otherwise no pipeline)
    (mkIf
      (
        config.telemetry.enable
        && config.telemetry.pipelines.metrics.hasSource
        && config.telemetry.pipelines.metrics.hasSink
      )
      {
        services.opentelemetry-collector.settings = {
          service.pipelines.metrics.processors = [
            "resourcedetection/system"
            "transform/host_name"
          ];
        };
      }
    )
    # wire logs processors (only when both a source and sink exist, otherwise no pipeline)
    (mkIf
      (
        config.telemetry.enable
        && config.telemetry.pipelines.logs.hasSource
        && config.telemetry.pipelines.logs.hasSink
      )
      {
        services.opentelemetry-collector.settings = {
          service.pipelines.logs.processors = [
            "resourcedetection/system"
            "transform/service_name"
            "groupbyattrs/service"
          ];
        };
      }
    )

    # enable debug logs or metrics
    # ----------------------------
    (mkIf
      (
        cfg.exporter.debug != null
        && config.telemetry.enable
        && config.telemetry.pipelines.${cfg.exporter.debug}.hasSource
      )
      {
        services.opentelemetry-collector.settings = {
          exporters.debug = {
            verbosity = "normal";
            sampling_initial = 5;
            sampling_thereafter = 200;
          };
          service.pipelines.${cfg.exporter.debug} = {
            exporters = [ "debug" ];
          };
        };
      }
    )

    # ship to downstream instances
    # ---------------------------
    (mkIf (cfg.exporter.endpoints != { } && config.telemetry.enable) {
      services.opentelemetry-collector.settings.exporters = mapAttrs' (name: endpoint: {
        name = "otlp/${name}";
        value = {
          endpoint = mkDefault endpoint;
          tls.insecure = mkDefault true;
        };
      }) cfg.exporter.endpoints;
    })
    (mkIf
      (
        cfg.exporter.endpoints != { }
        && config.telemetry.enable
        && config.telemetry.pipelines.logs.hasSource
      )
      {
        services.opentelemetry-collector.settings.service.pipelines.logs.exporters = map (
          name: "otlp/${name}"
        ) (attrNames cfg.exporter.endpoints);
      }
    )
    (mkIf
      (
        cfg.exporter.endpoints != { }
        && config.telemetry.enable
        && config.telemetry.pipelines.metrics.hasSource
      )
      {
        services.opentelemetry-collector.settings.service.pipelines.metrics.exporters = map (
          name: "otlp/${name}"
        ) (attrNames cfg.exporter.endpoints);
      }
    )

    # receive from other instances
    # ----------------------------
    (mkIf (cfg.receiver.endpoint != null && config.telemetry.enable) {
      services.opentelemetry-collector.settings.receivers.otlp.protocols.grpc.endpoint =
        cfg.receiver.endpoint;
    })
    (mkIf (
      cfg.receiver.endpoint != null && config.telemetry.enable && config.telemetry.pipelines.logs.hasSink
    ) { services.opentelemetry-collector.settings.service.pipelines.logs.receivers = [ "otlp" ]; })
    (mkIf (
      cfg.receiver.endpoint != null
      && config.telemetry.enable
      && config.telemetry.pipelines.metrics.hasSink
    ) { services.opentelemetry-collector.settings.service.pipelines.metrics.receivers = [ "otlp" ]; })

    # disable collector internal metrics
    # -----------------------------------
    (mkIf (config.telemetry.enable && config.telemetry.pipelines.anyComplete) {
      services.opentelemetry-collector.settings = {
        service.telemetry.metrics.level = "none";
      };
    })
  ];

}

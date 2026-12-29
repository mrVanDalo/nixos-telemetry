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

  # The collector runs with `DynamicUser`, so it cannot read files that
  # belong to another user. systemd copies each file into this directory and
  # makes it readable for the collector only.
  # https://systemd.io/CREDENTIALS/
  credentialsDirectory = "/run/credentials/opentelemetry-collector.service";
  credentialPath = credentialName: "${credentialsDirectory}/${credentialName}";

  withoutUnsetFiles = filterAttrs (_: file: file != null);

  # credential name -> file on the host
  exporterCredentials =
    exporterName: tls:
    withoutUnsetFiles {
      "exporter-${exporterName}-certificate-authority" = tls.certificateAuthorityFile;
      "exporter-${exporterName}-certificate" = tls.certificateFile;
      "exporter-${exporterName}-key" = tls.keyFile;
    };
  receiverCredentials = withoutUnsetFiles {
    "receiver-certificate" = cfg.receiver.tls.certificateFile;
    "receiver-key" = cfg.receiver.tls.keyFile;
    "receiver-client-certificate-authority" = cfg.receiver.tls.clientCertificateAuthorityFile;
  };
  credentials =
    optionalAttrs cfg.receiver.tls.enable receiverCredentials
    // concatMapAttrs (
      exporterName: exporter:
      optionalAttrs exporter.tls.enable (exporterCredentials exporterName exporter.tls)
    ) cfg.exporter.endpoints;

  # collector setting -> credential path, only for the files that are set
  credentialSettings =
    settingToCredentialName: availableCredentials:
    mapAttrs (_: credentialPath) (
      filterAttrs (_: credentialName: availableCredentials ? ${credentialName}) settingToCredentialName
    );

  exporterTlsSettings =
    exporterName: tls:
    if tls.enable then
      credentialSettings {
        ca_file = "exporter-${exporterName}-certificate-authority";
        cert_file = "exporter-${exporterName}-certificate";
        key_file = "exporter-${exporterName}-key";
      } (exporterCredentials exporterName tls)
    else
      { insecure = mkDefault true; };

  receiverTlsSettings = credentialSettings {
    cert_file = "receiver-certificate";
    key_file = "receiver-key";
    client_ca_file = "receiver-client-certificate-authority";
  } receiverCredentials;

  tlsFileOption =
    description:
    mkOption {
      type = nullOr path;
      default = null;
      inherit description;
    };

  exporterEndpoint = submodule {
    options = {
      endpoint = mkOption {
        type = str;
        example = "collector.example.org:4317";
        description = "Address of the downstream collector, as `host:port`.";
      };
      tls = {
        enable = mkEnableOption "TLS for the connection to this endpoint";
        certificateAuthorityFile = tlsFileOption ''
          Certificate authority that signed the certificate of the downstream
          collector, in PEM format. `null` uses the certificate authorities
          of the system.
        '';
        certificateFile = tlsFileOption ''
          Client certificate in PEM format. Set it together with `keyFile`
          for mutual TLS: the downstream collector then checks who sends.
        '';
        keyFile = tlsFileOption ''
          Private key of the client certificate in PEM format. Keep it out of
          the Nix store.
        '';
      };
    };
  };

  # The short form `"host:port"` means `{ endpoint = "host:port"; }`.
  exporterEndpointFromAddress = address: { endpoint = address; };
  exporterEndpointOrAddress = coercedTo str exporterEndpointFromAddress exporterEndpoint;
in
{
  options.telemetry.opentelemetry = {
    receiver.endpoint = mkOption {
      type = nullOr str;
      default = null;
      example = "0.0.0.0:4317";
      description = "endpoint to receive the opentelementry collector data from other collectors";
    };
    receiver.tls = {
      enable = mkEnableOption "TLS on the receiver endpoint";
      certificateFile = tlsFileOption ''
        Server certificate in PEM format. Required when TLS is enabled.
      '';
      keyFile = tlsFileOption ''
        Private key of the server certificate in PEM format. Required when
        TLS is enabled. Keep it out of the Nix store.
      '';
      clientCertificateAuthorityFile = tlsFileOption ''
        Certificate authority in PEM format. When set, the receiver uses
        mutual TLS: it accepts only collectors that present a client
        certificate signed by this certificate authority.
      '';
    };
    exporter.endpoints = mkOption {
      type = attrsOf exporterEndpointOrAddress;
      default = { };
      example = literalExpression ''
        {
          primary = "100.0.0.1:4317";
          backup = {
            endpoint = "collector.example.org:4317";
            tls = {
              enable = true;
              certificateAuthorityFile = "/run/secrets/certificate-authority.pem";
              certificateFile = "/run/secrets/client.pem";
              keyFile = "/run/secrets/client-key.pem";
            };
          };
        }
      '';
      description = ''
        Named OTLP/gRPC endpoints to ship telemetry to.
        Each attribute becomes a separate `otlp/<name>` exporter so the
        collector can fan out to one or more downstream collectors
        simultaneously.

        A value is either the address as a string, or an attribute set with
        `endpoint` and `tls`. The string form sends without encryption.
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
      services.opentelemetry-collector.settings.exporters = mapAttrs' (name: exporter: {
        name = "otlp/${name}";
        value = {
          endpoint = mkDefault exporter.endpoint;
          tls = exporterTlsSettings name exporter.tls;
        };
      }) cfg.exporter.endpoints;

      assertions = concatLists (
        mapAttrsToList (name: exporter: [
          {
            assertion = (exporter.tls.certificateFile == null) == (exporter.tls.keyFile == null);
            message = "telemetry.opentelemetry.exporter.endpoints.${name}.tls: set certificateFile and keyFile together.";
          }
          {
            assertion = exporter.tls.enable || exporterCredentials name exporter.tls == { };
            message = "telemetry.opentelemetry.exporter.endpoints.${name}.tls: files are set, but tls.enable is false. The exporter would send without encryption.";
          }
        ]) cfg.exporter.endpoints
      );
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
    (mkIf (cfg.receiver.endpoint != null && config.telemetry.enable && cfg.receiver.tls.enable) {
      services.opentelemetry-collector.settings.receivers.otlp.protocols.grpc.tls = receiverTlsSettings;
    })
    (mkIf config.telemetry.enable {
      assertions = [
        {
          assertion =
            !cfg.receiver.tls.enable
            || (cfg.receiver.tls.certificateFile != null && cfg.receiver.tls.keyFile != null);
          message = "telemetry.opentelemetry.receiver.tls: TLS is enabled, so set certificateFile and keyFile.";
        }
        {
          assertion = cfg.receiver.tls.enable || receiverCredentials == { };
          message = "telemetry.opentelemetry.receiver.tls: files are set, but tls.enable is false. The receiver would accept data without encryption.";
        }
      ];

      # hand the TLS files to the collector as systemd credentials
      systemd.services.opentelemetry-collector.serviceConfig.LoadCredential = mapAttrsToList (
        credentialName: file: "${credentialName}:${file}"
      ) credentials;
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

Check out [OPTIONS.md](./OPTIONS.md) for the full option reference.

A NixOS flake that makes it very easy to set up telemetry in your
infrastructure. The OpenTelemetry collector runs at the center of each machine.
Apps that scrape logs or metrics feed data into it when enabled. Apps that store
or visualize telemetry read from it when enabled. You can also forward
everything to another OpenTelemetry collector on a remote machine.

## How it works

Turn on the system with `telemetry.enable = true`. Every app is opt-in and
defaults to `false`. Enable each one you need with
`telemetry.<app>.enable = true`.

The collector starts automatically once a complete pipeline exists. A pipeline
is complete when a source and a sink are both enabled for the same signal type.
Without a matching pair the collector has nothing to do and will not start.

| Signal    | Receivers (sources)                         | Exporters (sinks)                            |
| --------- | ------------------------------------------- | -------------------------------------------- |
| Metrics   | `telemetry.telegraf`, `telemetry.netdata`   | `telemetry.prometheus`                       |
| Logs      | `telemetry.alloy`                           | `telemetry.loki`                             |
| (Forward) | `telemetry.opentelemetry.receiver.endpoint` | `telemetry.opentelemetry.exporter.endpoints` |

## Example setups

Here are some Examples which can be combined as you like.

### Metrics forwarded to a remote OTLP sink

Collect host metrics with Telegraf and forward them to a remote OpenTelemetry
collector over OTLP/gRPC.

```mermaid
graph LR
    subgraph Machine1["Machine 1"]
        Telegraf["Telegraf<br/>(host metrics)"]
        OTel["OpenTelemetry<br/>Collector"]
    end
    subgraph Machine2["Machine 2"]
        Remote["OTLP Sink<br/>100.64.0.1:4317"]
    end
    Telegraf --> OTel
    OTel -->|OTLP/gRPC| Remote
```

```nix
{
  # machine 1
  telemetry.enable = true;
  telemetry.telegraf.enable = true;
  telemetry.opentelemetry.exporter.endpoints.remote = "100.64.0.1:4317";
}
{
  # machine 2
  telemetry.enable = true;
  telemetry.opentelemetry.receiver.endpoint = "0.0.0.0:4317";
}
```

### Local observability stack with Grafana

Collect host metrics with Telegraf and journald logs with Alloy, store them in
local Prometheus and Loki, and visualize everything with Grafana — all on a
single machine.

```mermaid
graph LR
    subgraph Machine1["Machine 1"]
        Telegraf["Telegraf<br/>(host metrics)"]
        Alloy["Grafana Alloy<br/>(journald)"]
        OTel["OpenTelemetry<br/>Collector"]
        Prometheus["Prometheus<br/>(metrics storage)"]
        Loki["Loki<br/>(logs storage)"]
        Grafana["Grafana<br/>(visualization)"]
    end
    Telegraf --> OTel
    Alloy --> OTel
    OTel --> Prometheus
    OTel --> Loki
    Prometheus --- Grafana 
    Loki --- Grafana
```

```nix
{
  telemetry.enable = true;
  telemetry.telegraf.enable = true;
  telemetry.alloy.enable = true;
  telemetry.prometheus.enable = true;
  telemetry.loki.enable = true;
  telemetry.grafana.enable = true;
}
```

### Metrics and logs fan-out to two remote sinks

Collect host metrics with Telegraf and journald logs with Alloy, then fan both
signals out to two remote OpenTelemetry collectors simultaneously.

```mermaid
graph LR
    subgraph Machine1["Machine 1"]
        Telegraf["Telegraf<br/>(host metrics)"]
        Alloy["Grafana Alloy<br/>(journald)"]
        OTel["OpenTelemetry<br/>Collector"]
    end
    subgraph Machine2["Machine 2"]
        Primary["OTLP Sink<br/>100.64.0.1:4317"]
    end
    subgraph Machine3["Machine 3"]
        Secondary["OTLP Sink<br/>100.64.0.2:4317"]
    end
    Telegraf --> OTel
    Alloy --> OTel
    OTel -->|OTLP/gRPC| Primary
    OTel -->|OTLP/gRPC| Secondary
```

```nix
{
  # machine 1
  telemetry.enable = true;
  telemetry.telegraf.enable = true;
  telemetry.alloy.enable = true;
  telemetry.opentelemetry.exporter.endpoints.primary = "100.64.0.1:4317";
  telemetry.opentelemetry.exporter.endpoints.secondary = "100.64.0.2:4317";
}
{
  # machine 2
  telemetry.enable = true;
  telemetry.opentelemetry.receiver.endpoint = "0.0.0.0:4317";
}
{
  # machine 3
  telemetry.enable = true;
  telemetry.opentelemetry.receiver.endpoint = "0.0.0.0:4317";
}
```

## Usage

### Default import

Add this flake as an input to your own NixOS flake, then import the default
module into the NixOS configuration where you want telemetry:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-telemetry.url = "github:mrVanDalo/nixos-telemetry";
  };

  outputs =
    { self, nixpkgs, nixos-telemetry, ... }:
    {
      nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          nixos-telemetry.nixosModules.default
          {
            telemetry.enable = true;
            telemetry.telegraf.enable = true;
            telemetry.opentelemetry.exporter.endpoints.remote = "100.64.0.1:4317";
          }
        ];
      };
    };
}
```

`nixos-telemetry.nixosModules.default` is the only module you need to import: it
is the super-module that pulls in every app (`opentelemetry`, `telegraf`,
`alloy`, `loki`, `prometheus`, `netdata`, `grafana`). A `nixosModules.telemetry`
alias points at the same module.

### Low-footprint import

The flake uses
[flake-parts partitions](https://flake.parts/options/flake-parts-partitions.html):
development tooling (devshell, treefmt-nix) lives in the `nix/dev` and `nix/ci`
subflakes, so only `flake-parts` and `nixpkgs` end up in your `flake.lock` when
you depend on this flake — no extra lock entries from formatters or dev shells.

If you don't want any lock entries at all, declare the input as non-flake and
import the modules directory directly — the modules are plain NixOS modules with
no extra tooling dependencies:

```nix
nixos-telemetry = {
  url = "github:mrVanDalo/nixos-telemetry";
  flake = false;
};
```

```nix
...
modules = [
  "${nixos-telemetry}/modules"
  {
    telemetry.enable = true;
    telemetry.telegraf.enable = true;
    telemetry.opentelemetry.exporter.endpoints.remote = "100.64.0.1:4317";
  }
];
...
```

## Autowire

The idea is that you configure services the usual NixOS way, and the telemetry
system automatically collects telemetry from them.

At the moment, only Telegraf does that, but other apps will follow.

### Example

```nix
...
virtualisation.docker.enable = true;
...
telemetry.enable = true;
telemetry.telegraf.enable = true;
...
```

Telegraf then monitors Docker.

### How to disable autowiring

If you don't want this feature at all, set
[telemetry.autowire.enable](./OPTIONS.md#telemetryautowireenable) to `false`.
Autowiring is then disabled for every collector and app.

If you want to disable only specific services, use the service-related option of
each collector, e.g.
[telemetry.telegraf.autowire.docker.enable](./OPTIONS.md#telemetrytelegrafautowiredockerenable)
from the example above.

## labels

Here are labels, which we try to always set.

_host_name:_ The host name of the running system. The OpenTelemetry collector
reads it at run time with the
[resource detection processor](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/processor/resourcedetectionprocessor).
It does not use `networking.hostName`. Thus the label is correct when a tool
like [cloud-init](https://cloud-init.io/) sets the host name at boot. The
collector reads the host name again each minute and follows a change. On
metrics, the collector copies the host name to the label `host_name`. On logs,
Loki shows the resource attribute `host.name` as `host_name`. Forwarded data
keeps the host name of its origin.

_service_name:_ The service that the data describes. On logs, the OpenTelemetry
collector sets `service.name` from the systemd unit, and Loki shows it as
`service_name`. On metrics, each Telegraf input carries the tag `service_name`
with the same value, for example `prometheus`, `nginx` or `chronyd`. Inputs that
read host state (`cpu`, `mem`, `disk`, `zfs`, `smart` and similar) use the value
`system`. Query the Go runtime metrics of the Prometheus server with
`go_gc_heap_allocs_bytes_total{service_name="prometheus"}`.

The tag key is `service_name`, not `service.name`. The
[InfluxDB receiver](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/receiver/influxdbreceiver)
moves a tag with an OpenTelemetry resource key, like `service.name`, to the
resource. The
[Prometheus exporter](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/exporter/prometheusexporter)
then turns it into the `job` label, which collides with the `job` label of the
scrape. A plain tag stays a data point attribute and arrives as the
`service_name` label.

The module sets the tag with `mkDefault`. Override it like this:

```nix
services.telegraf.extraConfig.inputs.prometheus.tags.service_name = "metrics-store";
```

The module does not tag inputs that you add yourself. Add the tag to each input,
in the attribute set form or in the list form:

```nix
services.telegraf.extraConfig.inputs.ping = [
  {
    urls = [ "192.0.2.1" ];
    tags.service_name = "ping";
  }
];
```

If a scraped metric already has a `service_name` label, Telegraf keeps that
value and does not apply the tag of the input.

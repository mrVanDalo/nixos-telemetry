## telemetry.alloy.enable

Enable grafana-alloy to scrape journal logs. This is the replacement for
promtail which reached end of life.

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/alloy.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/alloy.nix)

## telemetry.autowire.enable

Master switch for automatically wiring telemetry collection for services
detected on the machine (e.g. nginx, mysql, docker). Can be overridden per
collector and per app, e.g. `telemetry.telegraf.autowire.mysql.enable`.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules)

## telemetry.enable

Whether to enable the NixOS telemetry system. This is the main switch that
orchestrates all telemetry functionality: it starts the OpenTelemetry collector
when a complete pipeline exists, and apps are individually opt-in
(`telemetry.&lt;app&gt;.enable`).

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules)

## telemetry.grafana.adminAccess

How the initial admin account access is configured:

- `anonymous`: anonymous access is enabled with the Viewer role, so dashboards
  can be viewed without logging in.
- `autogenerate`: a random admin password is generated on first start and stored
  in a file referenced via `$__file{}`. No anonymous access.
- `firstLoginChange`: the default admin credentials are used and Grafana forces
  a password change on first login. No anonymous access.

_Type:_ `one of "anonymous", "autogenerate", "firstLoginChange"`

_Default:_ `"firstLoginChange"`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix)

## telemetry.grafana.autogenerateSecretKey

Automatically generate a persistent Grafana secret key on first start and point
`security.secret_key` at it via `$__file{}`. Disable to manage the secret key
yourself.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix)

## telemetry.grafana.enable

Enable Grafana and auto-provision datasources for any telemetry backends that
are enabled (Loki, Prometheus).

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix)

## telemetry.grafana.http_addr

Address the Grafana HTTP server listens on.

_Type:_ `string`

_Default:_ `"127.0.0.1"`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix)

## telemetry.grafana.http_port

Port the Grafana HTTP server listens on.

_Type:_ `signed integer`

_Default:_ `3000`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/grafana.nix)

## telemetry.loki.disk_full_threshold

Fraction of disk usage (0.0–1.0) at which Loki&#39;s ingester WAL starts
rejecting incoming log pushes (upstream default: 0.9). When the disk holding
/var/lib/loki is at or above this fraction, every push fails with HTTP 503 and
the misleading error `Ingester is shutting down`; the OpenTelemetry collector
then fills its sending queue and drops logs. Crossing the threshold is logged
once by Loki (`disk usage exceeded threshold, throttling
writes`), and the
current usage is exposed as the metric `loki_ingester_wal_diskusage_percent`.

Setting this to `null` disables the threshold entirely, so Loki keeps accepting
pushes regardless of disk usage. On a truly full disk WAL writes can then fail
and data can be lost — prefer freeing space, or set a high value (e.g. `0.97`)
if the disk should stay protected.

_Type:_
`null or integer or floating point number between 0 and 1 (both inclusive)`

_Default:_ `0.9`

_Example:_ `0.97`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix)

## telemetry.loki.enable

Enable Loki as a log storage backend. When combined with `telemetry.enable`,
logs collected by the OpenTelemetry collector are pushed to Loki.

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix)

## telemetry.netdata.enable

enable netdata to collect metrics.

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/netdata.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/netdata.nix)

## telemetry.opentelemetry.exporter.debug

enable debug exporter.

_Type:_ `null or one of "logs", "metrics"`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints

Named OTLP/gRPC endpoints to ship telemetry to. Each attribute becomes a
separate `otlp/&lt;name&gt;` exporter so the collector can fan out to one or
more downstream collectors simultaneously.

A value is either the address as a string, or an attribute set with `endpoint`
and `tls`. The string form sends without encryption.

_Type:_ `attribute set of ((submodule) or string convertible to it)`

_Default:_ `{ }`

_Example:_
`{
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
}`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints.&lt;name&gt;.endpoint

Address of the downstream collector, as `host:port`.

_Type:_ `string`

_Default:_ ``

_Example:_ `"collector.example.org:4317"`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints.&lt;name&gt;.tls.certificateAuthorityFile

Certificate authority that signed the certificate of the downstream collector,
in PEM format. `null` uses the certificate authorities of the system.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints.&lt;name&gt;.tls.certificateFile

Client certificate in PEM format. Set it together with `keyFile` for mutual TLS:
the downstream collector then checks who sends.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints.&lt;name&gt;.tls.enable

Whether to enable TLS for the connection to this endpoint.

_Type:_ `boolean`

_Default:_ `false`

_Example:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.exporter.endpoints.&lt;name&gt;.tls.keyFile

Private key of the client certificate in PEM format. Keep it out of the Nix
store.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.receiver.endpoint

endpoint to receive the opentelementry collector data from other collectors

_Type:_ `null or string`

_Default:_ `null`

_Example:_ `"0.0.0.0:4317"`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.receiver.tls.certificateFile

Server certificate in PEM format. Required when TLS is enabled.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.receiver.tls.clientCertificateAuthorityFile

Certificate authority in PEM format. When set, the receiver uses mutual TLS: it
accepts only collectors that present a client certificate signed by this
certificate authority.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.receiver.tls.enable

Whether to enable TLS on the receiver endpoint.

_Type:_ `boolean`

_Default:_ `false`

_Example:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.opentelemetry.receiver.tls.keyFile

Private key of the server certificate in PEM format. Required when TLS is
enabled. Keep it out of the Nix store.

_Type:_ `null or absolute path`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/opentelemetry.nix)

## telemetry.ports.alloy

Loki receiver port opened by the OpenTelemetry collector. Alloy sends journal
logs to this port.

_Type:_ `signed integer`

_Default:_ `3500`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/alloy.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/alloy.nix)

## telemetry.ports.loki

Port the Loki HTTP server listens on. The OpenTelemetry collector sends logs to
this port.

_Type:_ `signed integer`

_Default:_ `3100`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/loki.nix)

## telemetry.ports.mongodb

Port of the MongoDB server that telegraf scrapes metrics from.

_Type:_ `signed integer`

_Default:_ `27017`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/ports.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/ports.nix)

## telemetry.ports.netdata

Port netdata exposes its metrics on. The OpenTelemetry collector scrapes metrics
from this port.

_Type:_ `signed integer`

_Default:_ `19999`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/netdata.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/netdata.nix)

## telemetry.ports.prometheus

Port the OpenTelemetry collector exposes Prometheus metrics on. Prometheus
scrapes this port.

_Type:_ `signed integer`

_Default:_ `8090`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix)

## telemetry.ports.telegraf

InfluxDB receiver port opened by the OpenTelemetry collector. Telegraf sends
metrics to this port.

_Type:_ `signed integer`

_Default:_ `8088`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.prometheus-exporters.autowire.bind.enable

Automatically enable the prometheus exporter with bind if the bind NixOS service
is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.chrony.enable

Automatically enable the prometheus exporter with chrony if the chrony NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.dovecot.enable

Automatically enable the prometheus exporter with dovecot if the dovecot NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.elasticsearch.enable

Automatically enable the prometheus exporter with elasticsearch if the
elasticsearch NixOS service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.fail2ban.enable

Automatically enable the prometheus exporter with fail2ban if the fail2ban NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.libvirt.enable

Automatically enable the prometheus exporter with libvirt if the libvirt NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.mongodb.enable

Automatically enable the prometheus exporter with mongodb if the mongodb NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.mysql.enable

Automatically enable the prometheus exporter with mysql if the mysql NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.nginx.enable

Automatically enable the prometheus exporter with nginx if the nginx NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.nvidia-gpu.enable

Automatically enable the prometheus exporter with nvidia-gpu if the nvidia-gpu
NixOS service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.postfix.enable

Automatically enable the prometheus exporter with postfix if the postfix NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.postgres.enable

Automatically enable the prometheus exporter with postgres if the postgres NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.redis.enable

Automatically enable the prometheus exporter with redis if the redis NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.smartctl.enable

Automatically enable the prometheus exporter with smartctl if the smartctl NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.unbound.enable

Automatically enable the prometheus exporter with unbound if the unbound NixOS
service is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.autowire.zfs.enable

Automatically enable the prometheus exporter with zfs if the zfs NixOS service
is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus-exporters.enable

Enable prometheus exporters to scrape service-level metrics. The node and
systemd exporters are always enabled when this is active; other exporters are
automatically wired when their corresponding NixOS service is detected on the
machine.

Can be overridden per app, e.g.
`telemetry.&#34;prometheus-exporters&#34;.autowire.nginx.enable`.

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus-exporters.nix)

## telemetry.prometheus.enable

enable prometheus and configure it to scrape opentelemetry collector metrics (in
case `telemetry.enable = true`).

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix)

## telemetry.prometheus.retentionTime

retention time of prometheus data. If you want to serialize a really long time,
use thanos.

_Type:_ `string`

_Default:_ `"30d"`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/prometheus.nix)

## telemetry.telegraf.autowire.chrony.enable

Automatically scrape chrony metrics with telegraf if chrony is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.docker.enable

Automatically scrape docker metrics with telegraf if docker is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.elasticsearch.enable

Automatically scrape elasticsearch metrics with telegraf if elasticsearch is set
up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.fail2ban.enable

Automatically scrape fail2ban metrics with telegraf if fail2ban is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.libvirt.enable

Automatically scrape libvirt metrics with telegraf if libvirt is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.memcached.enable

Automatically scrape memcached metrics with telegraf if memcached is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.mongodb.enable

Automatically scrape mongodb metrics with telegraf if mongodb is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.mysql.enable

Automatically scrape mysql metrics with telegraf if mysql is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.nginx.enable

Automatically scrape nginx metrics with telegraf if nginx is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.ntp.enable

Automatically scrape ntp metrics with telegraf if ntp is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.nvidia.enable

Automatically scrape nvidia metrics with telegraf if nvidia is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.podman.enable

Automatically scrape podman metrics with telegraf if podman is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.prometheus.enable

Automatically scrape prometheus metrics with telegraf if prometheus is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.rabbitmq.enable

Automatically scrape rabbitmq metrics with telegraf if rabbitmq is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.smartd.enable

Automatically scrape smartd metrics with telegraf if smartd is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.wireless.enable

Automatically scrape wireless metrics with telegraf if wireless is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.autowire.zfs.enable

Automatically scrape zfs metrics with telegraf if zfs is set up.

_Type:_ `boolean`

_Default:_ `true`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.enable

enable telegraf to collect metrics.

_Type:_ `boolean`

_Default:_ `false`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

## telemetry.telegraf.inputs.procstat.pattern

Regex pattern to select processes for procstat collection. This is not collected
automatically because depending on the pattern the amount of metrics can become
very big.

_Type:_ `null or string`

_Default:_ `null`

_Declared by:_

- [https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix](https://github.com/mrVanDalo/nixos-telemetry/tree/main/modules/telegraf.nix)

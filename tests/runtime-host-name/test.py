start_all()

# ── services come up without a build-time host name ───────────────────
machine.wait_for_unit("opentelemetry-collector.service")
machine.wait_for_unit("telegraf.service")
machine.wait_for_unit("alloy.service")
machine.wait_for_unit("loki.service")
machine.wait_for_unit("prometheus.service")
machine.wait_for_open_port(9090)
machine.wait_until_succeeds("curl -sf http://127.0.0.1:3100/ready", timeout=120)

# ── the host name is set after the collector started ──────────────────
# cloud-init sets the host name at boot, without ordering against the
# collector. Set it here while the collector already runs.
machine.succeed("echo runtime-host > /proc/sys/kernel/hostname")

# ── metrics carry the runtime host name ───────────────────────────────
# resourcedetection/system reads the host name again each minute, and
# transform/host_name copies it to the host_name label.
machine.wait_until_succeeds(
    """curl -sf -G http://127.0.0.1:9090/api/v1/query \
        --data-urlencode 'query=count({host_name="runtime-host"})' \
        | grep -qv '"result":\\[\\]'""",
    timeout=240,
)
print("Metrics verified: host_name=runtime-host")

# ── logs carry the runtime host name ──────────────────────────────────
# The metrics above prove that the collector read the new host name, so a
# log record from now on gets host.name=runtime-host, which loki shows as
# the host_name stream label.
machine.succeed("systemd-cat -t test-marker echo 'hello-from-runtime-host-name-test'")
machine.wait_until_succeeds(
    """curl -sf -G http://127.0.0.1:3100/loki/api/v1/query_range \
        --data-urlencode 'query={host_name="runtime-host"} |= "hello-from-runtime-host-name-test"' \
        --data-urlencode 'start='$(($(date +%s) - 3600))'000000000' \
        --data-urlencode 'end='$(($(date +%s) + 300))'000000000' \
        | grep -q 'hello-from-runtime-host-name-test'""",
    timeout=120,
)
print("Logs verified: host_name=runtime-host")
print("runtime-host-name test passed!")

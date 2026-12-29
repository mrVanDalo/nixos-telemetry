start_all()

# ── services come up ──────────────────────────────────────────────────
sink.wait_for_unit("opentelemetry-collector.service")
sink.wait_for_unit("prometheus.service")
sink.wait_for_open_port(4317)
sink.wait_for_open_port(9090)

for sender in (source, intruder):
    sender.wait_for_unit("opentelemetry-collector.service")
    sender.wait_for_unit("telegraf.service")


def metrics_query(host_name: str) -> str:
    return (
        "curl -sf -G http://127.0.0.1:9090/api/v1/query "
        f"--data-urlencode 'query=count({{host_name=\"{host_name}\"}})'"
    )


# ── source: client certificate, accepted ──────────────────────────────
# `sink` has no local metric source, so each metric with host_name="source"
# arrived over the mutual TLS link.
sink.wait_until_succeeds(
    metrics_query("source") + """ | grep -qv '"result":\\[\\]'""",
    timeout=180,
)
print("Metrics forwarded source -> sink over mutual TLS verified")

# ── intruder: no client certificate, rejected ─────────────────────────
# The exporter of `intruder` logs the TLS alert that the sink sends.
intruder.wait_until_succeeds(
    "journalctl -u opentelemetry-collector -b --no-pager | grep -qi 'tls: certificate required'",
    timeout=180,
)

# The rejection is in the journal and `source` already delivered, so the
# intruder had the same time to deliver. No metric of it reached the sink.
result = sink.succeed(metrics_query("intruder"))
assert '"result":[]' in result, f"sink accepted metrics from intruder: {result}"
print("Collector without client certificate rejected")

# ── plaintext: rejected ───────────────────────────────────────────────
# A plaintext HTTP/2 request gets no HTTP response from the TLS endpoint.
intruder.fail("curl -s --http2-prior-knowledge --max-time 10 http://sink:4317/")
print("forward-mtls test passed!")

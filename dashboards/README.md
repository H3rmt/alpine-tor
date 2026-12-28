# Tor Metrics Grafana Dashboard

`tor-relay.json` is a Grafana dashboard for the metrics exported by Tor's `MetricsPort` in the pinned Tor package. It covers the Tor build/flags, traffic, connections, circuits, streams, overload and congestion counters, DoS counters, relay cell activity, and exit DNS metrics.

## Enable scraping

The Helm chart disables metrics by default. Enable its internal metrics Service and (if you use Prometheus Operator) its `ServiceMonitor`, for example:

```yaml
metrics:
  enabled: true
  serviceMonitor:
    enabled: true
```

The Prometheus Operator `ServiceMonitor` CRD must be installed, and your Prometheus instance must select the chart's ServiceMonitor labels. Tor's MetricsPort is sensitive; do not expose it publicly. The chart uses a ClusterIP Service, and its NetworkPolicy can restrict scraping to selected namespaces.

## Import

In Grafana, import `tor-relay.json`, select your Prometheus data source, then choose the Tor target from the `instance` variable. The dashboard expects the standard Tor metric names and labels from the `/metrics` endpoint.

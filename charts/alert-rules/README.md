# alert-rules

Application chart that renders the alerts and recording rules vmalert evaluates, as `VMRule` objects.

## What it does

- Renders one `VMRule` per entry of `mixins`. The rule groups pass through as values.
- Renders the cluster's own rules as templates: cluster, backup, device, Dragonfly, OpenBao,
  platform and uptime alerts.
- Needs the VictoriaMetrics operator CRDs in the cluster.
- Tests live in `charts/alert-rules/tests/`. The values sets in `ci/` are linted and rendered by the checks.

## Install

The package is published on release as an OCI chart.

```sh
helm install alert-rules oci://ghcr.io/ostendorf-cloud/charts/alert-rules \
  --namespace monitoring \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `mixins` | `{}` | Name to the rule groups of one upstream file, as Prometheus writes them. |
| `chartChecksum` | `""` | Changes when the chart's own files change, so a release rolls. |

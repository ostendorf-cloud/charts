# grafana-config

Application chart that renders what Grafana reads and its own chart does not create.

## What it does

- Renders an `ExternalSecret` for the admin login, with the keys `username` and `password`.
- Renders an `ExternalSecret` for the OIDC client when `oidc.enabled` is set.
- Renders one `ConfigMap` per dashboard that the dashboard sidecar picks up.
- Never holds a credential. The values only name paths in OpenBao.
- Needs External Secrets in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install grafana-config oci://ghcr.io/ostendorf-cloud/charts/grafana-config \
  --namespace monitoring \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `admin.secretName` | `grafana-admin` | Secret the Grafana chart's `admin.existingSecret` names. |
| `admin.store`, `admin.key` | none, required | ClusterSecretStore and path of the admin login. |
| `admin.refreshInterval` | `1h` | How often External Secrets reads again. |
| `oidc.enabled` | `false` | Renders the OIDC client Secret. |
| `oidc.secretName` | `grafana-oidc` | Secret Grafana's environment reads. |
| `oidc.store`, `oidc.key` | none, required with `oidc.enabled` | ClusterSecretStore and path of the client. |
| `dashboards` | `{}` | Dashboard name to `folder` and `json`. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

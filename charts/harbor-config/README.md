# harbor-config

What Harbor's upstream chart only names. The chart renders the Secret with the registry's SeaweedFS
key, from OpenBao through External Secrets. The Harbor release reads it as
`persistence.imageChartStorage.s3.existingSecret`.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- External Secrets, with a `ClusterSecretStore` on the SeaweedFS key mount.
- A Harbor release that names `s3.secretName` as its existing secret.

## Values

| Value | Description |
| --- | --- |
| `s3.secretName` | Name of the Secret the ExternalSecret creates. Required |
| `s3.store` | `ClusterSecretStore` on the SeaweedFS key mount. Required |
| `s3.key` | Path inside the store, with `access_key` and `secret_key`. Required |
| `s3.refreshInterval` | ExternalSecret refresh interval, default `1h` |

A missing required value fails the render and names the value.

## Behaviour

- The Secret holds `REGISTRY_STORAGE_S3_ACCESSKEY` and `REGISTRY_STORAGE_S3_SECRETKEY`.
- The registry and registryctl read both keys with `envFrom`.
- The ExternalSecret owns the Secret, so it goes with the release.

## Uninstall

Everything the chart renders is removed, the Secret included.

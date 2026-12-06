# openbao-secret

Application chart that renders Secrets from OpenBao for charts that only name a Secret.

## What it does

- Renders one `ExternalSecret` per entry of `secrets`. The Secret is owned by it and goes with the release.
- Reads each data item from a key and property of the store's mount.
- Builds the Secret from a Go template over the fetched keys when an entry has `template`.
- Fails the render when `secrets` is empty or an entry has no data.
- Needs External Secrets in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install demo-secrets oci://ghcr.io/ostendorf-cloud/charts/openbao-secret \
  --namespace demo \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `store` | none, required | ClusterSecretStore every entry reads from. |
| `refreshInterval` | `1h` | How often External Secrets reads again. |
| `secrets` | none, required | List of entries with `name`, `data`, and optionally `template` and `type`. |

An item of `data` has `secretKey`, `key` and `property`, and may name its own `store`.

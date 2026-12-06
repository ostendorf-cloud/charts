# external-secrets-store

Application chart that renders the `ClusterSecretStore` objects every `ExternalSecret` reads OpenBao through.

## What it does

- Renders one cluster scoped store per entry of `stores`, one per kv v2 mount.
- Logs in with the Kubernetes auth method at `authPath` as the ServiceAccount of External Secrets.
- Fails the render when `stores` is empty.
- Needs External Secrets and an OpenBao with the auth path and role in place.

## Install

The package is published on release as an OCI chart.

```sh
helm install external-secrets-store oci://ghcr.io/ostendorf-cloud/charts/external-secrets-store \
  --namespace external-secrets \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `stores` | none, required | Store name to `mount`. The name is what an `ExternalSecret` references. |
| `server` | none, required | The OpenBao API, the active Service. |
| `authPath` | none, required | Mount path of the Kubernetes auth method. |
| `role` | `external-secrets` | Role used to log in. |
| `serviceAccount.name`, `serviceAccount.namespace` | `external-secrets`, `external-secrets` | The ServiceAccount that logs in. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

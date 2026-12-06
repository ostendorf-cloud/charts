# cert-manager-issuers

Application chart that renders the production and staging `ClusterIssuer` and the Cloudflare token
Secret they solve DNS challenges with.

## What it does

- Renders two ACME `ClusterIssuer` objects, production and staging, for the zones in `dnsZones`.
- Renders an `ExternalSecret` that keeps the token Secret `cloudflare-api-token` in step with OpenBao.
- Never holds the token. It is read from OpenBao by External Secrets.
- The release goes into the namespace cert-manager is installed in.
- Needs cert-manager and External Secrets in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install cert-manager-issuers oci://ghcr.io/ostendorf-cloud/charts/cert-manager-issuers \
  --namespace cert-manager \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `cloudflareToken.store` | none, required | The ClusterSecretStore of the token's kv mount. |
| `cloudflareToken.key` | none, required | Path of the token inside the mount. |
| `cloudflareToken.property` | `api_token` | Field to read. |
| `cloudflareToken.refreshInterval` | `1h` | How often External Secrets reads again. |
| `dnsZones` | none, required | DNS zones the issuers solve challenges for. |

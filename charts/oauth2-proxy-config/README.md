# oauth2-proxy-config

Application chart that renders what oauth2-proxy needs behind the Gateway's ExternalAuth filter.

## What it does

- Renders an `ExternalSecret` for the OIDC client and the cookie secret, read from OpenBao.
- Renders a `ReferenceGrant` that admits the routes of `routeNamespaces` to the oauth2-proxy Service.
- Never holds a credential. The values only name paths in OpenBao.
- Needs External Secrets and the Gateway API CRDs in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install oauth2-proxy-config oci://ghcr.io/ostendorf-cloud/charts/oauth2-proxy-config \
  --namespace keycloak \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `credentials.secretName` | `oauth2-proxy-credentials` | Secret the oauth2-proxy chart's `config.existingSecret` names. |
| `credentials.store`, `credentials.key` | none, required | ClusterSecretStore and path of the client. |
| `credentials.refreshInterval` | `1h` | How often External Secrets reads again. |
| `service` | `oauth2-proxy` | Service the protected routes point at. |
| `routeNamespaces` | `[]` | Namespaces of the protected routes. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

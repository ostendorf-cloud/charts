# gateway

Application chart that renders the private and the public Gateway, their listeners and certificates.

## What it does

- Renders two `Gateway` objects, each on its own pair of fixed IPv4 and IPv6 addresses.
- Renders a listener `https-<hostname>` and a `Certificate` per hostname, dots replaced by hyphens.
- A listener only accepts routes from the namespace of its application.
- Renders a `GatewayClass`, a `CiliumGatewayClassConfig` and an HTTPRoute that redirects HTTP to HTTPS.
- Needs the Gateway API CRDs, Cilium and cert-manager in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install gateway oci://ghcr.io/ostendorf-cloud/charts/gateway \
  --namespace gateway-api \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `address`, `addressV6` | none, required | Addresses of the private Gateway. |
| `publicAddress`, `publicAddressV6` | none, required | Addresses of the public Gateway. |
| `issuer` | `letsencrypt` | ClusterIssuer the certificates come from. |
| `routes` | `{}` | Application name to `namespace` and `hostnames`. A hostname has `name` and `public`. |

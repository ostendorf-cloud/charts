# cilium-bgp

Application chart that renders the Cilium BGP configuration and the address pool for LoadBalancer services.

## What it does

- Renders a `CiliumLoadBalancerIPPool` from `loadBalancerBlocks`.
- Renders a `CiliumBGPClusterConfig` with one `CiliumBGPPeerConfig` per address family.
- Renders a `CiliumBGPAdvertisement` that advertises LoadBalancer addresses only.
- Adds the IPv6 session only when `bgp.peerAddressV6` is set.
- Fails the render when `loadBalancerBlocks` is empty.
- Needs Cilium with the BGP control plane in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install cilium-bgp oci://ghcr.io/ostendorf-cloud/charts/cilium-bgp \
  --namespace kube-system \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `loadBalancerBlocks` | none, required | List of `start` and `stop` addresses handed to LoadBalancer services. |
| `bgp.clusterASN` | none, required | ASN of the cluster. Cast to int64. |
| `bgp.peerASN` | none, required | ASN of the router. Cast to int64. |
| `bgp.peerAddress` | none, required | IPv4 address of the router. |
| `bgp.peerAddressV6` | `""` | IPv6 address of the router. Adds a second session. |
| `bgp.nodeSelector` | control plane label | Nodes that peer the router. |

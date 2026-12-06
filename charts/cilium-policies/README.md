# cilium-policies

Application chart that renders the cluster wide Cilium policies.

## What it does

- Renders one `CiliumClusterwideNetworkPolicy` for DNS visibility.
- The policy sends every pod's DNS through the DNS proxy of the Cilium agent, so Hubble sees it.
- The policy allows every name and turns default deny off, so it changes no verdict.
- Renders nothing with `dnsVisibility.enabled` set to `false`.
- Needs Cilium in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install cilium-policies oci://ghcr.io/ostendorf-cloud/charts/cilium-policies \
  --namespace kube-system
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `dnsVisibility.enabled` | `true` | Renders the policy. |
| `dnsVisibility.server.namespace` | `coredns` | Namespace of the cluster DNS server. |
| `dnsVisibility.server.labels` | `k8s-app: coredns` | Pod labels of the cluster DNS server. |
| `dnsVisibility.excludedNamespaces` | `[]` | Namespaces whose pods are not selected. |

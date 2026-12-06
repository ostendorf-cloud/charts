# opencloud

OpenCloud as a single process. Its posixfs storage root is on the NAS dataset, its own state on
Longhorn. Logins come from Keycloak. Every secret arrives in one Secret that another release builds.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- A claim of an `nfs-volume` release on the NAS dataset, named in `storage.claim`.
- A Secret built from OpenBao by another release, named in `secretName`.
- A storage class for the state volume.
- Cilium and the Prometheus Operator CRDs, only for `metrics.enabled`.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `storage.claim` | NAS claim that holds the storage root. Required |
| `storage.mountPath` | Mount path of the NAS claim, default `/mnt/opencloud` |
| `state.storageClass` | Storage class of the state volume, default `longhorn` |
| `state.size` | Size of the state volume, default `10Gi` |
| `state.mountPath` | Mount path of the state volume, default `/var/lib/opencloud` |
| `uid` | User of the process, must own the files on the NAS. Default `1000` |
| `gid` | Group of the process and `fsGroup` of the pod. Default `1000` |
| `env` | Plain environment as a map. Required |
| `secretName` | Secret loaded with `envFrom`. Required |
| `port` | Port of the proxy and of the Service, default `9200` |
| `csp` | Contents of OpenCloud's `csp.yaml`. Empty keeps the compiled in policy |
| `resources` | Requests and limits of the container, default none |
| `metrics.enabled` | Expose the debug port, with a ServiceMonitor and a CiliumNetworkPolicy. Default `false` |
| `metrics.port` | Debug port, default `9205` |
| `metrics.collector.namespace` | Namespace of the collector, default `monitoring` |
| `metrics.collector.podLabels` | Labels of the collector pods. Required with `metrics.enabled` |

A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because posixfs tolerates no second writer.
- The probes request `/health` on the proxy port.
- A changed `csp` rolls the pod through a checksum annotation.
- With `metrics.enabled` the pod gets ingress default deny. The policy names the Gateways,
  the node, the release namespace and the collector.
- The collector may only read `GET /metrics` on the debug port, because the same port serves `/config`.

## Uninstall

The state volume claim stays, with `helm.sh/resource-policy: keep`. It holds the accounts.
Everything else is removed. The NAS claim belongs to another release and is not touched.

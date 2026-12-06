# rustdesk

RustDesk's self hosted server. `hbbs` (ID and rendezvous) and `hbbr` (relay) run in one pod, behind
their own dual stack LoadBalancer. The key pair comes from OpenBao through External Secrets.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- Cilium LB IPAM, which honours the `lbipam.cilium.io/ips` annotation.
- External Secrets, with a `ClusterSecretStore` that holds the key pair.
- A storage class for the data volume.

## Values

| Value | Description |
| --- | --- |
| `image` | `rustdesk-server` image with tag and digest. Both containers use it. Required |
| `loadBalancerIP` | Fixed IPv4 address of the Service. Required |
| `loadBalancerIPv6` | Fixed IPv6 address of the Service. Required |
| `key.store` | `ClusterSecretStore` that holds the key pair. Required |
| `key.key` | Path in the store, with `private_key` and `public_key`. Required |
| `key.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `storage.storageClass` | Storage class of the data volume, default `longhorn` |
| `storage.size` | Size of the data volume, default `1Gi` |
| `resources` | Requests and limits of both containers, default none |

A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because the volume is `ReadWriteOnce`.
- The Service uses `externalTrafficPolicy: Local`, so `hbbs` sees the real source address.
- Changing the key pair breaks every client configured with the old public key.

## Uninstall

The data volume claim stays, with `helm.sh/resource-policy: keep`. Everything else is removed.

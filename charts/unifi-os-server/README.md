# unifi-os-server

UniFi OS Server, the self-hosted UniFi controller, as a single pod. The image runs systemd and every
bundled service in one privileged container. One LoadBalancer Service carries all ports on fixed
addresses.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- A namespace that allows a privileged pod.
- Cilium LB IPAM, which honours the `lbipam.cilium.io/ips` annotation.
- A default storage class, or one named per volume.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `systemIp` | Hostname devices inform to, passed as `UOS_SYSTEM_IP`. Default empty |
| `loadBalancerIP` | Fixed IPv4 address of the Service. Required |
| `loadBalancerIPv6` | Fixed IPv6 address. Setting it makes the Service dual stack |
| `cgroup.hostMount` | Bind mount the node's `/sys/fs/cgroup`, default `false` |
| `ports.<name>` | `enabled`, `port`, `targetPort` and `protocol` of one Service port |
| `persistence.data.size` | Size of the data volume, default `20Gi` |
| `persistence.data.storageClass` | Storage class of the data volume, default the cluster default |
| `persistence.mongo.size` | Size of the MongoDB volume, default `10Gi` |
| `persistence.mongo.storageClass` | Storage class of the MongoDB volume, default the cluster default |
| `resources` | Requests and limits of the container, default none |
| `probes.<startup,liveness,readiness>` | `periodSeconds` and `failureThreshold` of the probe |
| `terminationGracePeriodSeconds` | Time systemd gets to stop the services, default `180` |

The ports `webui`, `inform`, `stun` and `speedtest` are on by default.
The ports `syslog`, `hotspot-https` and `hotspot-http` are off.
A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because two pods on the same volumes corrupt MongoDB.
- The Service uses `externalTrafficPolicy: Local`, so devices keep their source address.
- L2 discovery is absent on purpose. Adoption goes through the inform URL.

## Uninstall

Both volume claims stay, with `helm.sh/resource-policy: keep`. They hold every device's adoption key.
Everything else is removed.

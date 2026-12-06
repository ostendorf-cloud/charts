# zigbee-proxy

A serial Zigbee coordinator on a node, bridged to TCP with socat. The proxy takes a static address on
a VM VLAN through a second Multus interface, so a VM reaches the coordinator over the node's bridge
instead of USB passthrough. A watchdog container deletes the pod when socat cannot listen for a while.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- Multus with the `bridge` and `host-local` CNI plugins.
- A node bridge `br<vlan>` for the VM VLAN.
- The coordinator plugged into the node, with a stable path under `/dev/serial/by-id`.
- A namespace that allows a privileged pod and a `hostPath` volume.

## Values

| Value | Description |
| --- | --- |
| `image` | socat image with tag and digest. Required |
| `watchdogImage` | Image of the watchdog container, with `sh`, `curl` and `date`. Required |
| `node` | Node the coordinator is plugged into. Required |
| `device` | Path of the coordinator under `/dev/serial/by-id`. Required |
| `baudRate` | Serial speed, default `115200` |
| `bridge` | Node bridge of the VM VLAN, for example `br21`. Required |
| `address` | Address of the proxy in CIDR notation, outside the DHCP pool. Required |
| `subnet` | Subnet of the VLAN. Required |
| `port` | TCP port the proxy listens on, default `6638` |
| `client` | The only client address the proxy accepts. Required |
| `debug` | Hexdump every byte into the pod log, default `false` |
| `failuresBeforeUnhealthy` | Failed listen attempts before NotReady, default `3` |
| `watchdog.intervalSeconds` | Check interval of the watchdog, default `15` |
| `watchdog.graceSeconds` | Time unhealthy before the pod is deleted, default `120` |
| `watchdog.resources` | Requests and limits of the watchdog |
| `resources` | Requests and limits of the socat container |

A missing required value fails the render and names the value.
An `address` without a prefix length fails it too.

## Behaviour

- The proxy serves one client at a time. A Zigbee coordinator never has two clients.
- The StatefulSet name gives the pod a stable name. The Role lets the watchdog delete only that pod.
- The pod has no gateway on the VLAN interface. Its default route stays on the pod network.

## Uninstall

Everything is removed. Nothing stays behind.

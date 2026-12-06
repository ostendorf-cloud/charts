# home-assistant

Home Assistant OS as a KubeVirt VM. CDI imports the disk from the HAOS image. The VM has a bridge
into a VM VLAN and USB devices passed through from the node.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- KubeVirt and CDI.
- Multus with a network attachment for the VM VLAN.
- The USB devices exposed as node resources, only with `usbDevices`.

## Values

| Value | Description |
| --- | --- |
| `running` | Start the VM, default `false` |
| `haosVersion` | HAOS release the disk is imported from. Quote it. Required |
| `node` | Node the USB devices are plugged into. Required |
| `network` | Multus network attachment. Required |
| `macAddress` | MAC the DHCP lease is bound to. Required |
| `cpuCores` | CPU cores, default `2` |
| `memory` | Guest memory, default `4Gi` |
| `diskSize` | Size of the disk, default `32Gi` |
| `usbDevices` | Resource names of the USB devices passed through, default none |

A missing required value fails the render and names the value.

## Behaviour

- The disk is a DataVolume of its own, so CDI imports it while the VM is halted.
- The VM boots with UEFI and without Secure Boot, as HAOS requires.
- The VM has one bridged interface and no pod network.
- The eviction strategy is `None`, because a VM with host devices cannot migrate.
- The VM is pinned to `node`.

## Uninstall

The VM and the disk stay, with `helm.sh/resource-policy: keep`. The disk is Home Assistant itself.

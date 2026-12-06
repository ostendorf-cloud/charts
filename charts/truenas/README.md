# truenas

TrueNAS as a KubeVirt VM. The chart renders an empty boot disk and the VirtualMachine. An installer
ISO that CDI imports is optional. The VM has a bridge into a VM VLAN and the disk controllers passed
through from the node.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- KubeVirt and CDI.
- Multus with a network attachment for the VM VLAN.
- The disk controllers bound to `vfio-pci` and exposed as node resources.

## Values

| Value | Description |
| --- | --- |
| `running` | Start the VM, default `false` |
| `node` | Node the controllers are in. Required |
| `network` | Multus network attachment. Required |
| `macAddress` | MAC the DHCP lease is bound to. Required |
| `hostDevices` | Resource names of the PCI devices passed through, once per device. Required |
| `cpuCores` | CPU cores, default `4` |
| `memory` | Guest memory, default `8Gi` |
| `bootDiskSize` | Size of the boot disk, default `32Gi` |
| `installerIsoUrl` | TrueNAS ISO attached as a CD-ROM, empty attaches none |
| `installerIsoSize` | Size of the installer disk, default `4Gi` |

A missing required value fails the render and names the value.

## Behaviour

- The boot disk is empty. The pool is on the drives behind the passed through controllers.
- The boot disk comes first. While it is empty, the firmware falls through to the installer.
- The VM boots with UEFI and without Secure Boot.
- The VM has one bridged interface and no pod network.
- The eviction strategy is `None`, because a VM with host devices cannot migrate.
- Removing `installerIsoUrl` removes the installer disk.

## Uninstall

The VM and the boot disk stay, with `helm.sh/resource-policy: keep`. The installer disk is removed.

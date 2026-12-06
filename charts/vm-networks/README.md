# vm-networks

Application chart that renders the Multus network attachments VMs use for VLANs.

## What it does

- Renders one `NetworkAttachmentDefinition` `vlan<id>` per entry of `vlans`, in the release namespace.
- Attaches a bridge `br<id>` that has to exist on the node. The node takes no address on it.
- Leaves IPAM empty, so a VM gets its address from the DHCP server of the VLAN.
- A VM in another namespace references an attachment as `<namespace>/vlan<id>`.
- Needs Multus in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install vm-networks oci://ghcr.io/ostendorf-cloud/charts/vm-networks \
  --namespace kubevirt \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `vlans` | `[]` | VLAN IDs exposed to VMs. |

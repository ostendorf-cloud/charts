# nfs-volume

Application chart that renders a static NFS `PersistentVolume` and the claim bound to it.

## What it does

- Renders one `PersistentVolume` for an NFS export and one `PersistentVolumeClaim` for it.
- Mounts read only by default, in the volume itself.
- Forces the NFS protocol version instead of negotiating it.
- The claim lands in the namespace of the release.

## Install

The package is published on release as an OCI chart.

```sh
helm install media oci://ghcr.io/ostendorf-cloud/charts/nfs-volume \
  --namespace media \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `server` | none, required | Address of the NFS server. |
| `path` | none, required | Export path. |
| `size` | none, required | Declared capacity. Nothing enforces it on NFS. |
| `readOnly` | `true` | Mounts the export read only. |
| `nfsVersion` | `4.1` | NFS protocol version. |
| `mountOptions` | `[]` | Extra mount options after the version. |
| `accessMode` | `ReadOnlyMany` | Access mode of both objects. |

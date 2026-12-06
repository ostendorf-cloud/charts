# mealie

Mealie, a recipe manager. The database lives in CloudNativePG and the uploads on Longhorn. The
Secret with the database password and the client secret comes from another release.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- A Secret built from OpenBao by another release, named in `secretName`.
- A storage class for the data volume.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `port` | Port of the backend and of the Service, default `9000` |
| `data.storageClass` | Storage class of the data volume. Required |
| `data.size` | Size of the data volume. Required |
| `data.mountPath` | Mount path of the data volume, default `/app/data` |
| `fsGroup` | Group the volume is handed to, default `911` |
| `env` | Plain environment as a map, nothing secret, default none |
| `secretName` | Secret loaded with `envFrom`. Required |
| `secretChecksum` | Checksum of the Secret's composition, rolls the pod on a change. Required |
| `resources` | Requests and limits of the container, default none |

A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because the volume is `ReadWriteOnce`.
- The probes use `/api/app/about`, which answers without the database.
- A changed `env` or `secretChecksum` rolls the pod through a checksum annotation.

## Uninstall

The data volume claim stays, with `helm.sh/resource-policy: keep`. Everything else is removed.

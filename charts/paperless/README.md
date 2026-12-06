# paperless

Paperless NGX. The documents live on a NAS claim, the search index on Longhorn. Everything secret
arrives in one Secret that another release builds from OpenBao.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- A claim of an `nfs-volume` release on the NAS dataset, named in `storage.claim`.
- A Secret built from OpenBao by another release, named in `secretName`.
- A storage class for the data volume.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `port` | Port of the application and of the Service, default `8000` |
| `storage.claim` | NAS claim that holds the documents. Required |
| `storage.mountPath` | Mount path of the NAS claim, default `/mnt/paperless` |
| `storage.mediaPath` | Media directory inside the claim. Required |
| `storage.consumePath` | Consume directory inside the claim. Required |
| `data.storageClass` | Storage class of the data volume, default `longhorn` |
| `data.size` | Size of the data volume. Required |
| `data.mountPath` | Mount path of the data volume, default `/usr/src/paperless/data` |
| `uid` | Owner of the files on the NAS, mapped through `USERMAP_UID`. Default `0` |
| `gid` | Group of the files on the NAS, mapped through `USERMAP_GID`. Default `0` |
| `env` | Plain environment as a map, nothing secret, default none |
| `secretName` | Secret loaded with `envFrom`. Required |
| `secretChecksum` | Checksum of the Secret's composition, rolls the pod on a change. Required |
| `resources` | Requests and limits of the container, default none |
| `chartChecksum` | Set by the release, no template reads it |

A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because the data volume is `ReadWriteOnce`.
- An init container creates the media and consume directories as the owner of the dataset.
- The main container starts as root and drops to its own user, mapped to `uid` and `gid`.
- The probes request the root path, which needs neither the database nor the broker.
- A changed `env` or `secretChecksum` rolls the pod through a checksum annotation.

## Uninstall

The data volume claim stays, with `helm.sh/resource-policy: keep`. Everything else is removed.
The NAS claim belongs to another release and is not touched.

# backup

Offsite backups for the cluster. One CronJob snapshots etcd with talos-backup and a second one prunes
old snapshots. One CronJob per opted in SeaweedFS bucket mirrors it into the offsite object storage
with rclone.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- External Secrets, with a `ClusterSecretStore` that serves the offsite keys from OpenBao.
- The Talos CRD `talos.dev/v1alpha1` `ServiceAccount` and a talos module that grants `os:etcd:backup`
  to the namespace. Only needed with `etcd.enabled`.
- A namespace that allows the restricted pod security level. Every pod meets it.

## Values

| Value | Description |
| --- | --- |
| `offsite.endpoint` | Full URL of the offsite object storage, scheme included |
| `offsite.region` | Region the endpoint serves |
| `rcloneImage` | rclone image, pinned by digest. Used by the prune job and every bucket copy |
| `etcd.enabled` | Render the snapshot and prune jobs. Default `false` |
| `etcd.image` | talos-backup image |
| `etcd.bucket` | Offsite bucket for the snapshots |
| `etcd.schedule` | Snapshot schedule, default `0 1 * * *` |
| `etcd.clusterName` | Cluster name, also the key prefix in the bucket |
| `etcd.ageRecipient` | Public age key the snapshot is encrypted to. Required |
| `etcd.retainDays` | Age in days after which the prune job deletes a snapshot, default 30 |
| `etcd.pruneSchedule` | Prune schedule, default `30 1 * * *` |
| `etcd.store` | `ClusterSecretStore` that holds the offsite key |
| `etcd.key` | OpenBao key of the offsite credential |
| `etcd.accessProperty` | Property of the access key, default `access_key` |
| `etcd.secretProperty` | Property of the secret key, default `secret_key` |
| `etcd.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `bucketCopies.bucket` | Offsite bucket, each copy goes into a prefix named after its source bucket |
| `bucketCopies.store` | `ClusterSecretStore` that holds the offsite key |
| `bucketCopies.key` | OpenBao key of the offsite credential |
| `bucketCopies.accessProperty` | Property of the access key, default `access_key` |
| `bucketCopies.secretProperty` | Property of the secret key, default `secret_key` |
| `bucketCopies.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `bucketCopies.buckets.<name>.schedule` | Schedule of the copy of the SeaweedFS bucket `<name>` |
| `source.endpoint` | In cluster S3 endpoint of SeaweedFS |
| `source.accessKey` | SeaweedFS admin access key, written into a Secret |
| `source.secretKey` | SeaweedFS admin secret key, written into a Secret |

A missing required value fails the render and names the value.

## Behaviour

- The copy is a `rclone sync --checksum`. A deleted source object disappears offsite too.
- The prune job deletes everything under the cluster prefix older than `etcd.retainDays`.
- While the External Secrets are not ready, the CronJobs wait on their Secrets.

## Uninstall

Removing the release removes the CronJobs, ExternalSecrets and Secrets. The objects in the offsite
buckets stay.

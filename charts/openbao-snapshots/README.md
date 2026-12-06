# openbao-snapshots

Raft snapshots of OpenBao, written straight to the offsite object storage, and a job that prunes them
by age. Nothing in the path depends on SeaweedFS.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- External Secrets, with a `ClusterSecretStore` that serves the offsite key.
- A Kubernetes auth method in OpenBao at `authPath` with a role bound to the release's ServiceAccount
  and namespace. Until it exists every run fails at the login.

## Values

| Value | Description |
| --- | --- |
| `baoImage` | Image with the `bao` CLI, pinned by tag and digest. Required |
| `rcloneImage` | Image with rclone, pinned by tag and digest. Required |
| `baoAddr` | API address of the active OpenBao Service. Required |
| `authPath` | Kubernetes auth mount, the job logs in at `auth/<authPath>/login`. Required |
| `role` | Role of that login, default `openbao-snapshots` |
| `offsite.endpoint` | Full URL of the offsite object storage, scheme included |
| `offsite.region` | Region the endpoint serves |
| `offsite.bucket` | Bucket that holds only these snapshots |
| `offsite.store` | `ClusterSecretStore` that holds the offsite key |
| `offsite.key` | Path of the credential in the store |
| `offsite.accessProperty` | Property of the access key, default `access_key` |
| `offsite.secretProperty` | Property of the secret key, default `secret_key` |
| `offsite.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `schedule` | Snapshot schedule, default `0 4 * * *` |
| `pruneSchedule` | Prune schedule, default `30 4 * * *` |
| `retainDays` | Age in days after which a snapshot is deleted, default 30 |
| `chartChecksum` | Free value that changes the release |

A missing required value fails the render and names the value.

## Behaviour

- An init container takes the snapshot into a memory backed volume. The main container uploads it.
- The prune job deletes everything in the bucket older than `retainDays`.
- A snapshot is encrypted by OpenBao's barrier. Without the unseal key it cannot be read.

## Uninstall

Removing the release removes the CronJobs, the ServiceAccount, the ExternalSecret and its Secret.
The snapshots in the bucket stay.

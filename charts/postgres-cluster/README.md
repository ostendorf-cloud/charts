# postgres-cluster

One CloudNativePG cluster for one application, in the application's namespace. A release holds the
`Cluster`, its Barman Cloud `ObjectStore`, a `ScheduledBackup`, the owner's credentials and the
offsite key from OpenBao through External Secrets, and the `PodMonitor` for its metrics.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.
It is its own chart and does not wrap the upstream cloudnative-pg cluster chart.

## Prerequisites

- The CloudNativePG operator and the Barman Cloud plugin.
- External Secrets, with a `ClusterSecretStore` for the owner's password and one for the offsite key.
- The Prometheus Operator `PodMonitor` CRD.
- The `ImageVolume` feature gate, when `cluster.extensions` is used.

## Values

| Value | Description |
| --- | --- |
| `cluster.name` | Name of the Cluster and prefix of every object here. Required |
| `cluster.instances` | Number of instances, at least 1, default 2 |
| `cluster.imageName` | PostgreSQL image with tag and digest. Required |
| `cluster.storageClass` | Storage class of each instance. Required |
| `cluster.size` | Volume size of each instance. Required |
| `cluster.database` | Database created at bootstrap. Required |
| `cluster.owner` | Role that owns the database. Required |
| `cluster.extensions[]` | Extension images mounted read only: `name`, `image`, optional `extensionControlPath` and `dynamicLibraryPath` |
| `cluster.sharedPreloadLibraries` | Libraries PostgreSQL loads at startup |
| `cluster.databaseExtensions` | Extensions created in the database at initdb |
| `cluster.ownerSuperuser` | Promote the owner to superuser at initdb, default `false` |
| `credentials.store` | `ClusterSecretStore` that holds the owner's password. Required |
| `credentials.key` | Path in the store, with `username` and `password`. Required |
| `credentials.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `offsite.endpoint` | Full URL of the offsite object storage |
| `offsite.region` | Region the endpoint serves |
| `offsite.bucket` | Bucket, backups go under `<namespace>/` |
| `offsite.store` | `ClusterSecretStore` that holds the offsite key |
| `offsite.key` | Path of the offsite credential |
| `offsite.accessProperty` | Property of the access key, default `access_key` |
| `offsite.secretProperty` | Property of the secret key, default `secret_key` |
| `offsite.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `backup.schedule` | Six field cron of the base backup, default `0 0 3 * * *` |
| `backup.retention` | Retention of base backups and WAL, default `14d` |
| `restore.source` | Name of another cluster in the namespace to restore from instead of initdb |
| `restore.targetTime` | RFC 3339 time for point in time recovery, empty for the latest state |
| `chartChecksum` | Free value that changes the release |

A missing required value fails the render and names the value.

## Behaviour

- Every object carries `helm.sh/resource-policy: keep` and the label `app.kubernetes.io/instance`.
- Instances never share a node.
- The superuser has no password Secret.
- A restore ignores `cluster.databaseExtensions` and `cluster.ownerSuperuser`. The data brings them.

## Uninstall

Every object stays, the Cluster with its volumes, the Secrets, the ObjectStore and the PodMonitor.
Remove them by hand with the label `app.kubernetes.io/instance=<release>`.

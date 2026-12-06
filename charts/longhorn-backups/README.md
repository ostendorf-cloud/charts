# longhorn-backups

Application chart that renders the credential Longhorn's backup target reads and the recurring backup jobs.

## What it does

- Renders an `ExternalSecret` that keeps the Secret `secretName` in step with OpenBao.
- Renders one `RecurringJob` per entry of `jobs`.
- Never holds the access key. The values only name its path in OpenBao.
- Fails the render when `jobs` is empty or a job has no group.
- Needs Longhorn and External Secrets in the cluster.
  The Longhorn release points `defaultBackupStore.backupTargetCredentialSecret` at `secretName`.

## Install

The package is published on release as an OCI chart.

```sh
helm install longhorn-backups oci://ghcr.io/ostendorf-cloud/charts/longhorn-backups \
  --namespace longhorn-system \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `secretName` | `longhorn-backup-target` | Name of the credential Secret. |
| `target.endpoint` | none, required | Full URL of the object storage, scheme included. |
| `target.store`, `target.key` | none, required | ClusterSecretStore and path of the key. |
| `target.accessProperty`, `target.secretProperty` | `access_key`, `secret_key` | Fields to read. |
| `target.refreshInterval` | `1h` | How often External Secrets reads again. |
| `jobs` | none, required | Job name to `task`, `cron`, `retain`, `concurrency` and `groups`. |

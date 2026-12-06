# postgres-retention

A CronJob that deletes rows older than a retention period from an application's PostgreSQL tables.
It is for applications that keep visitor data and offer no retention of their own.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- A Secret that holds a libpq connection URI for the database owner of the application.
- Tables with a `created_at` column.
- A PostgreSQL image with `psql`, which runs as uid 26.

## Values

| Value | Description |
| --- | --- |
| `schedule` | Cron schedule of the deletion, in UTC. Required |
| `image` | Image with `psql`. Required |
| `retention` | Age as a PostgreSQL interval of whole days, months or years, for example `14 months`. Required |
| `tables` | Tables to prune by their `created_at` column, lowercase SQL identifiers. Required |
| `databaseUrl.secretName` | Secret that holds the connection URI. Required |
| `databaseUrl.key` | Key in that Secret, default `DATABASE_URL` |
| `resources` | Requests and limits of the container |
| `chartChecksum` | Free value that changes the release. No template reads it |

A missing required value fails the render and names the value.
A `retention` that is not whole days, months or years fails it. So does a table name that is not a
lowercase SQL identifier.

## Behaviour

- All statements run in one transaction. A missing table fails the run and deletes nothing.
- A run ends after 600 seconds, so a lock never blocks every later run.
- The CronJob is named after the release. An alert can watch the job by that name.

## Uninstall

Removing the release removes the CronJob. Deleted rows stay deleted.

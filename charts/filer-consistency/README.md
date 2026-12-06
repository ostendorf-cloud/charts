# filer-consistency

A nightly CronJob that compares the metadata stores of the SeaweedFS filers against each other.
It runs `weed filer.sync.verify` for pod 0 against every other filer pod. A difference fails the job.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- A SeaweedFS StatefulSet of filers behind a headless Service, so every pod has its own DNS name.
- The image of the filers, which carries the `weed` binary.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with the `weed` binary. Required |
| `schedule` | Cron schedule, default `0 2 * * *` |
| `filer.service` | Headless Service of the filers. Required |
| `filer.podPrefix` | Name prefix of the filer pods, the StatefulSet name. Required |
| `filer.replicas` | Number of filer pods, default 3 |
| `filer.port` | HTTP port of the filers, default 8888 |
| `settle` | Entries newer than this are skipped, default `1h` |
| `path` | Directory both sides are walked from, default `/buckets` |
| `chartChecksum` | Free value that changes the release |

A missing required value fails the render and names the value.

## Behaviour

- The job never retries. A difference is still there on the second attempt.
- The loop keeps going after a failed pair and fails the job at the end.
- The pod runs as `nobody` on a read only root filesystem.

## Uninstall

Removing the release removes the CronJob. Nothing else stays behind.

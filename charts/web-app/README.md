# web-app

A stateless HTTP application from a single image. The chart renders a Deployment and a ClusterIP
Service for the Gateway route. A ServiceAccount, a PodDisruptionBudget, a ServiceMonitor and
ExternalSecrets are optional.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- External Secrets with a `ClusterSecretStore`, only for `secretEnv` and `imagePullSecret`.
- The Prometheus Operator CRDs, only for `metrics.enabled`.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `containerPort` | Port the application listens on. Required |
| `servicePort` | Port of the Service, default `80` |
| `replicas` | Replica count, default `1`. Two or more add a PodDisruptionBudget |
| `strategy` | `RollingUpdate` (default) or `Recreate` |
| `probePath` | Path of the liveness probe, and of the readiness probe unless set below, default `/` |
| `readinessProbePath` | Separate readiness path, default empty |
| `startupProbe.failureThreshold` | Attempts of the startup probe, default `0` renders none |
| `startupProbe.periodSeconds` | Period of the startup probe, default `10` |
| `args` | Arguments for the image's entrypoint, default none |
| `metrics.enabled` | Render a ServiceMonitor for the application port, default `false` |
| `metrics.path` | Path of the metrics, default `/metrics` |
| `metrics.interval` | Scrape interval, default `30s` |
| `env` | Plain variables as a list of `name` and `value` |
| `secretEnv.store` | `ClusterSecretStore` of the variables |
| `secretEnv.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `secretEnv.variables` | List of `name`, `key`, `property` and an optional `store` |
| `secretEnv.templates` | Variables composed from the fetched ones, needs `variables` |
| `imagePullSecret.store` | `ClusterSecretStore` of the pull secret, empty renders none |
| `imagePullSecret.key` | Path of the dockerconfigjson in the store |
| `imagePullSecret.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `podAnnotations` | Annotations on the pod |
| `serviceAccount.create` | Render a ServiceAccount and mount its token, default `false` |
| `serviceAccount.name` | Name of the ServiceAccount, required with `create` |
| `emptyDirs` | List of `name`, `mountPath` and `sizeLimit` |
| `secretVolumes` | List of `name`, `secretName` and `mountPath`, mounted read only |
| `realIp.trustedCidrs` | Trusted proxy ranges for the nginx realip module, empty turns it off |
| `podSecurityContext` | Pod security context, default `RuntimeDefault` seccomp |
| `containerSecurityContext` | Container security context, default no privilege escalation |
| `resources` | Requests and limits of the container, default none |

A missing required value fails the render and names the value.

## Behaviour

- Every object is named after the release.
- The pods spread over nodes where possible and never by requirement.
- A changed `realIp` range rolls the pods through a checksum annotation.
- The pod gets no service account token unless `serviceAccount.create` is set.

## Uninstall

Everything the chart renders is removed.

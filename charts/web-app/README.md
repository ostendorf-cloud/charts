# web-app

An HTTP application from a single image. The chart renders a Deployment, a ClusterIP Service for the
Gateway route and a NetworkPolicy. Claims of its own, an HTTPRoute, a ServiceAccount, a
PodDisruptionBudget, a ServiceMonitor and ExternalSecrets are optional.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- External Secrets with a `ClusterSecretStore`, only for `secretEnv` and `imagePullSecret`.
- The Prometheus Operator CRDs, only for `metrics.enabled`.
- The Gateway API CRDs and the gateway chart with the listeners, only for `route.enabled`.
- A CNI that enforces NetworkPolicy. Without one the policy has no effect.

## Dependencies

- `ostendorf-netpol` renders the NetworkPolicy, see [its README](../ostendorf-netpol/README.md).
- `ostendorf-http-route` renders the optional route, see [its README](../ostendorf-http-route/README.md).
- Both are library charts of this repository on a `file://` path. Run `helm dependency build charts/web-app` first.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `nameOverride` | The `app.kubernetes.io/name` label, the pod selector and the container name, default the release name |
| `fullnameOverride` | The name of every object, default the release name |
| `containerPort` | Port the application listens on. Required |
| `servicePort` | Port of the Service, default `80` |
| `replicas` | Replica count, default `1`. Two or more add a PodDisruptionBudget |
| `strategy` | `RollingUpdate` (default) or `Recreate` |
| `spreadOverNodes` | Soft topology spread over the nodes, default `true` |
| `probePath` | Path of the liveness probe, and of the readiness probe unless set below, default `/` |
| `readinessProbePath` | Separate readiness path, default empty |
| `startupProbe.failureThreshold` | Attempts of the startup probe, default `0` renders none |
| `startupProbe.periodSeconds` | Period of the startup probe, default `10` |
| `livenessProbe.failureThreshold` | Failed liveness checks before a restart, default `3` |
| `args` | Arguments for the image's entrypoint, default none |
| `metrics.enabled` | Render a ServiceMonitor for the application port, default `false` |
| `metrics.path` | Path of the metrics, default `/metrics` |
| `metrics.interval` | Scrape interval, default `30s` |
| `env` | Plain variables, a list of `name` and `value` or a map of name to value |
| `envChecksum` | Pod annotation `checksum/env` over `env`, default `false` |
| `secretEnv.store` | `ClusterSecretStore` of the variables |
| `secretEnv.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `secretEnv.variables` | List of `name`, `key`, `property` and an optional `store` |
| `secretEnv.templates` | Variables composed from the fetched ones, needs `variables` |
| `existingSecret.name` | Secret of another release, loaded with `envFrom`, empty loads none |
| `existingSecret.checksum` | Checksum of that Secret, the pod annotation `checksum/secret`. Required with `name` |
| `imagePullSecret.store` | `ClusterSecretStore` of the pull secret, empty renders none |
| `imagePullSecret.key` | Path of the dockerconfigjson in the store |
| `imagePullSecret.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `imagePullSecrets` | Further existing pull Secrets, a list of `name` |
| `podAnnotations` | Annotations on the pod |
| `podLabels` | Further labels on the pod. The name and instance labels stay |
| `serviceAccount.create` | Render a ServiceAccount and mount its token, default `false` |
| `serviceAccount.name` | Name of the ServiceAccount, required with `create` |
| `emptyDirs` | List of `name`, `mountPath` and `sizeLimit` |
| `secretVolumes` | List of `name`, `secretName` and `mountPath`, mounted read only |
| `volumeClaims` | Claims of the release, a list of `name`, `mountPath`, `storageClass` and `size`, all required |
| `volumes`, `volumeMounts` | Further volumes and mounts in Kubernetes syntax, appended after the rendered ones |
| `realIp.trustedCidrs` | Trusted proxy ranges for the nginx realip module, empty turns it off |
| `podSecurityContext` | Pod security context, default `RuntimeDefault` seccomp. Set `fsGroup` here |
| `containerSecurityContext` | Container security context, default no privilege escalation |
| `resources` | Requests and limits of the container, default none |
| `nodeSelector`, `tolerations`, `affinity` | Scheduling of the pod in Kubernetes syntax, default none |
| `route.enabled` | Render the HTTPRoute, default `false` |
| `route.name`, `route.service`, `route.port` | Route name and backend, default the release name and `servicePort` |
| `route.*` | The other route values of `ostendorf-http-route`, see its README |
| `networkPolicy.enabled` | Render the NetworkPolicy, default `true` |
| `networkPolicy.dns.to` | Where DNS runs, default CoreDNS. Must not be empty |
| `networkPolicy.scraper.from` | Who may scrape metrics. Shared contract, this chart does not read it yet |
| `networkPolicy.extraIngress` | Further ingress rules, appended as they are |
| `networkPolicy.extraEgress` | Further egress rules, appended as they are. The app's own targets go here |

A missing required value fails the render and names the value.

## Behaviour

- Every object is named after `fullnameOverride`, default the release name. A claim is named `<fullname>-<name>`.
- Every object carries `app.kubernetes.io/name` from `nameOverride` and `app.kubernetes.io/instance` from the release.
- Unlike a chart from `helm create`, both default to the release name and never join the chart name.
  This keeps every name and selector of a 0.1.0 release.
- The pods spread over nodes where possible and never by requirement, unless `spreadOverNodes` is off.
- A changed `realIp` range rolls the pods through a checksum annotation.
- `envChecksum` and `existingSecret.checksum` add the annotations `checksum/env` and `checksum/secret` to the pod.
- The pod gets no service account token unless `serviceAccount.create` is set.
- Every claim of `volumeClaims` is `ReadWriteOnce`. Run such an app with one replica and `strategy: Recreate`.

## NetworkPolicy

- The policy follows the contract of `ostendorf-netpol`. It is on by default and selects the pods by their labels.
- Ingress admits `containerPort` from any source and closes every other port.
- Egress admits DNS and the rules of `networkPolicy.extraEgress`, nothing else.
- The chart has no egress target of its own, because every app reaches different services.
  List the database, the identity provider and anything the app fetches in `extraEgress`.
- `networkPolicy.enabled: false` renders no policy. Use it to rule the policy out when an app loses a connection.

## Route

- `route.enabled` renders the HTTPRoute of `ostendorf-http-route`, and the redirect route when `route.redirects` is set.
- The route values are the ones of the library, nested under `route`. Its guards apply.
- Off by default, so an app whose route lives in a release of the chart `http-route` gains no second route.

## Migrate a chart of its own

An app that had a chart of its own keeps its object names, labels and claims in this chart.
A Deployment selector cannot change in place, and a new claim name is a new, empty volume.

- Set `nameOverride` to the fixed name label of the old chart.
- Keep the release name, so the Deployment, the Service and the claims keep their names.
- Name each claim of `volumeClaims` with the suffix of the old claim, for example `data` for `<release>-data`.
- Set `envChecksum` when the old chart carried `checksum/env`, so the pod template stays the same.
- Move `secretName` and `secretChecksum` to `existingSecret.name` and `existingSecret.checksum`.
- Move `fsGroup` into `podSecurityContext`, next to the `seccompProfile`.

`ci/mealie.yaml` is the chart `mealie` in these values. With `networkPolicy.enabled=false` it renders the objects
of the chart `mealie` unchanged. With the policy on, the NetworkPolicy is the only added object.

## Uninstall

- Every object is removed, except the claims of `volumeClaims`.
- A claim carries `helm.sh/resource-policy: keep` and stays with its data. Delete it by hand once the data can go.

# dragonfly-instance

Application chart that renders one Dragonfly for one application, in the application's namespace.

## What it does

- Renders a `Dragonfly` object. The operator runs a StatefulSet of `replicas` pods, one master.
- The application reaches the master through the Service `<name>` on port 6379.
- Renders an `ExternalSecret` for the password, kept in OpenBao. No password enters the chart.
- Renders a `PodMonitor` and a `CiliumNetworkPolicy` that lets the metrics collector scrape the admin port.
- Needs the Dragonfly operator, External Secrets and the monitoring CRDs in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install demo-cache oci://ghcr.io/ostendorf-cloud/charts/dragonfly-instance \
  --namespace demo \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `name` | none, required | Name of the Dragonfly, its StatefulSet and its Service. |
| `image` | none, required | Image with tag and digest. |
| `replicas` | `2` | Pods, one master and the rest replicas. |
| `threads` | `1` | Threads per pod. |
| `memory`, `cpu` | `320Mi`, `50m` | Request and limit at once. |
| `args` | `[]` | Extra flags. |
| `credentials.store`, `credentials.key` | none, required | ClusterSecretStore and path of the password. |
| `snapshot.cron`, `snapshot.size` | `0 * * * *`, `1Gi` | Snapshot schedule and volume size. |
| `snapshot.storageClass` | none, required | Storage class of the snapshot volumes. |
| `tolerationSeconds` | `30` | How long a pod stays bound to an unreachable node. |
| `metricsCollector.namespace`, `metricsCollector.podLabels` | `monitoring`, collector labels | Pods allowed to scrape metrics. |

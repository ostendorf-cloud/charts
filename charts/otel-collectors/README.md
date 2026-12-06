# otel-collectors

Application chart that renders every collector of the cluster as `OpenTelemetryCollector` objects.

## What it does

- Renders `node`, a DaemonSet on the host network for pod logs, Talos logs and kubelet stats.
- Renders `metrics`, a StatefulSet with the Target Allocator for every monitor and the control plane.
- Renders `cluster`, one replica for cluster metrics and events.
- Renders `gateway`, a StatefulSet that receives OTLP and writes to the backends with a persistent queue.
- Renders a LoadBalancer Service for syslog from devices, only when `gateway.deviceLogs.devices` is set.
- Renders the ServiceAccounts and read only cluster access the collectors need.
- Needs the OpenTelemetry Operator in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install otel-collectors oci://ghcr.io/ostendorf-cloud/charts/otel-collectors \
  --namespace monitoring \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `image` | none, required | Collector image of the contrib distribution, tag included. |
| `clusterName` | none, required | Value of `k8s.cluster.name` on everything. |
| `storageClass` | none, required | Storage class of the queue volumes of the gateway. |
| `replicas` | `2` | Replicas of `metrics`, `gateway` and the Target Allocator. |
| `talos.logsPort`, `talos.kmsgPort` | `6050`, `6051` | Ports Talos sends service and kernel logs to. They must differ. |
| `gateway.externalPort` | `4319` | Receiver vmauth forwards OTLP writes from outside to. |
| `gateway.queueSize` | none, required | Size of the persistent queue per gateway pod. |
| `gateway.backends.metrics`, `.logs`, `.traces` | none, required | OTLP URLs of every backend instance per signal. |
| `gateway.deviceLogs.loadBalancerIP` | `""` | Address the devices send syslog to. |
| `gateway.deviceLogs.devices` | `{}` | Device name to `port` and `dns`. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

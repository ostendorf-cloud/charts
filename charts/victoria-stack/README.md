# victoria-stack

Application chart that renders the VictoriaMetrics, VictoriaLogs and VictoriaTraces backends and their alerting.

## What it does

- Renders two instances per signal, `a` and `b`, on different nodes: `VMSingle`, `VLSingle` and `VTSingle`.
- Renders a `VMAuth` per signal in front of its pair.
- Renders a `VMAlert` per metrics instance and a `VMAlertmanager` with a Telegram receiver.
- Renders `ExternalSecret` objects for the bot token and the optional heartbeat URL, read from OpenBao.
- Renders a `ServiceMonitor` for the stack's own metrics.
- Needs the VictoriaMetrics operator, External Secrets and the monitoring CRDs in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install victoria-stack oci://ghcr.io/ostendorf-cloud/charts/victoria-stack \
  --namespace monitoring \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `images.<component>.repository`, `.tag` | tag required | Image of `metrics`, `logs`, `traces`, `vmauth` and `vmalert`. |
| `storageClass` | none, required | Storage class of every instance. |
| `signals.<signal>.size`, `.retention` | none, required | Volume size and retention of `metrics`, `logs` and `traces`. |
| `signals.metrics.memory` | none, required | Memory of a metrics instance. |
| `signals.logs.maxDiskBytes`, `signals.traces.maxDiskBytes` | none, required | Disk use at which the oldest data is dropped. |
| `authReplicas` | `2` | vmauth replicas per signal. |
| `gateway.host` | none, required | Host of the collector gateway. |
| `gateway.externalPort` | `4319` | External OTLP receiver of the gateway. |
| `alertmanager.replicas` | `2` | Alertmanager replicas. |
| `alertmanager.telegram.chatId` | none, required | Telegram chat that receives alerts. |
| `alertmanager.telegram.store`, `.key` | none, required | ClusterSecretStore and path of the bot token. |
| `alertmanager.heartbeat.enabled` | `false` | Pushes the Watchdog alert to an uptime monitor. |
| `alertmanager.heartbeat.store`, `.key` | none, required with `enabled` | ClusterSecretStore and path of the push URL. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

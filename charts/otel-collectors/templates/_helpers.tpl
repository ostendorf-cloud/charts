{{- define "otel-collectors.labels" -}}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: otel-collectors
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{- define "otel-collectors.image" -}}
{{ required "image is required" .Values.image }}
{{- end }}

{{- /*
Where the node, metrics and cluster collectors send: the gateway's internal
receiver, which adds nothing from the connection, so their own pod never ends
up on what they forward. Every gateway pod through the headless Service, with
the exporters' round_robin balancer: through the ClusterIP each collector's one
gRPC connection stuck to one gateway, which then wrote 136 MB/s of queue while
the other wrote 4 (2026-09-30).
*/ -}}
{{- define "otel-collectors.internalEndpoint" -}}
dns:///gateway-collector-headless.{{ .Release.Namespace }}.svc:4417
{{- end }}

{{- /*
service.name and service.namespace where the telemetry did not bring its own,
in the order the semantic conventions give for Kubernetes: the
app.kubernetes.io/name label, then the workload, then the container. An SDK's
unknown_service placeholder counts as not set.
*/ -}}
{{- define "otel-collectors.serviceNameStatements" -}}
- context: resource
  statements:
    - set(attributes["service.name"], attributes["k8s.pod.label.app.kubernetes.io/name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.pod.label.app.kubernetes.io/name"] != nil
    - set(attributes["service.name"], attributes["k8s.deployment.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.deployment.name"] != nil
    - set(attributes["service.name"], attributes["k8s.statefulset.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.statefulset.name"] != nil
    - set(attributes["service.name"], attributes["k8s.daemonset.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.daemonset.name"] != nil
    - set(attributes["service.name"], attributes["k8s.cronjob.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.cronjob.name"] != nil
    - set(attributes["service.name"], attributes["k8s.job.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.job.name"] != nil
    - set(attributes["service.name"], attributes["k8s.container.name"]) where (attributes["service.name"] == nil or IsMatch(attributes["service.name"], "^unknown_service")) and attributes["k8s.container.name"] != nil
    - set(attributes["service.namespace"], attributes["k8s.namespace.name"]) where attributes["service.namespace"] == nil and attributes["k8s.namespace.name"] != nil
{{- end }}

{{- /*
The Kubernetes metadata k8s_attributes adds to a pod's telemetry. The label
becomes k8s.pod.label.<key>, the semantic convention form.
*/ -}}
{{- define "otel-collectors.k8sAttributesExtract" -}}
metadata:
  - k8s.namespace.name
  - k8s.pod.name
  - k8s.pod.uid
  - k8s.node.name
  - k8s.container.name
  - k8s.deployment.name
  - k8s.replicaset.name
  - k8s.statefulset.name
  - k8s.daemonset.name
  - k8s.cronjob.name
  - k8s.job.name
labels:
  - tag_name: k8s.pod.label.app.kubernetes.io/name
    key: app.kubernetes.io/name
    from: pod
{{- end }}

{{- /*
Batches counted in items, with an upper bound. batch: {} inherits the queue's
default sizer, requests, and merges up to 8192 of them with no maximum: a few
cAdvisor and kube-state-metrics scrapes became one gRPC message over the
gateway's limit and were dropped whole, up included.
*/ -}}
{{- define "otel-collectors.batch" -}}
sizer: items
flush_timeout: 1s
min_size: 2000
max_size: 5000
{{- end }}

{{- define "otel-collectors.memoryLimiter" -}}
check_interval: 1s
limit_percentage: 80
spike_limit_percentage: 25
{{- end }}

{{- /*
The collector's own metrics on every interface, which the operator's
ServiceMonitor (observability.metrics) scrapes.
*/ -}}
{{- define "otel-collectors.telemetry" -}}
metrics:
  level: normal
  readers:
    - pull:
        exporter:
          prometheus:
            host: 0.0.0.0
            port: 8888
{{- end }}

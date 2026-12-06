{{- define "victoria-stack.labels" -}}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: victoria-stack
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{- /*
The two instances of a pair on different nodes. Required, not preferred: with
longhorn-local each volume is bound to the node it was created on, so two on
one node would lose both copies with it.
*/ -}}
{{- define "victoria-stack.pairAffinity" -}}
podAntiAffinity:
  requiredDuringSchedulingIgnoredDuringExecution:
    - topologyKey: kubernetes.io/hostname
      labelSelector:
        matchLabels:
          monitoring.ostendorf.systems/pair: {{ . }}
{{- end }}

{{- define "victoria-stack.image" -}}
repository: {{ required "images.*.repository is required" .repository | quote }}
tag: {{ required "images.*.tag is required" .tag | quote }}
{{- end }}

{{- define "victoria-stack.storage" -}}
storageClassName: {{ required "storageClass is required" .storageClass | quote }}
accessModes:
  - ReadWriteOnce
resources:
  requests:
    storage: {{ required "signals.*.size is required" .size | quote }}
{{- end }}

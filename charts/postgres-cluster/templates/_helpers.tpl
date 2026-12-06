{{- /* The Cluster's name, which every other object here is named after. */ -}}
{{- define "postgres-cluster.name" -}}
{{- required "cluster.name is required" .Values.cluster.name -}}
{{- end -}}

{{- /*
Every object of a cluster is kept on release removal, not only the Cluster. A
kept Cluster without its ObjectStore or its offsite Secret would keep running
with archiving failing, pile WAL up on its volume until the primary stops, and
take no backup meanwhile. The label is what removing them by hand selects on.
*/ -}}
{{- define "postgres-cluster.metadata" -}}
namespace: {{ .Release.Namespace }}
labels:
  app.kubernetes.io/instance: {{ .Release.Name }}
annotations:
  helm.sh/resource-policy: keep
{{- end -}}

{{- /* The Barman Cloud plugin, as the Cluster and the backups name it. */ -}}
{{- define "postgres-cluster.plugin" -}}
barman-cloud.cloudnative-pg.io
{{- end -}}

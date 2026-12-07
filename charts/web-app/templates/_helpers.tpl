{{- /*
Copyright 2026 Simon Ostendorf
SPDX-License-Identifier: Apache-2.0
*/ -}}

{{/*
The application's name: nameOverride, or the release name when it is empty. It is the
app.kubernetes.io/name label and the container name. Unlike a chart from helm create the default is
the release name, not the chart name, because every web-app release has carried that label since
0.1.0 and a Deployment selector cannot change in place.
*/}}
{{- define "web-app.name" -}}
{{- .Values.nameOverride | default .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
The name of every object: fullnameOverride, or the release name when it is empty. Unlike a chart
from helm create it never appends the chart name or nameOverride, so the names of a 0.1.0 release
and of an app that moved here keep their names. Claims, ConfigMaps and Secrets append a suffix.
*/}}
{{- define "web-app.fullname" -}}
{{- .Values.fullnameOverride | default .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
The labels of every object and of the pods, as a YAML mapping. They are the selector labels too:
the Deployment, the Service, the PodDisruptionBudget, the ServiceMonitor and the NetworkPolicy
select by exactly these.
*/}}
{{- define "web-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "web-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

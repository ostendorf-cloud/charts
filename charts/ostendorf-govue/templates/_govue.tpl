{{/*
The name of the app, the app.kubernetes.io/name of every object: nameOverride when set, else the
chart name. Cut at 63 characters. Context: the root context of the consuming chart.
*/}}
{{- define "ostendorf-govue.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
The full name of the release, the name of the main Service and the base of the other names.
fullnameOverride wins when set. Else it is the release name alone when that contains the name, and
<release>-<name> otherwise. Cut at 63 characters. Context: the root context.
*/}}
{{- define "ostendorf-govue.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := include "ostendorf-govue.name" . -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
The name of the metrics Service: <fullname>-metrics, part of the metrics contract of
ostendorf-netpol. A fullname longer than 55 characters is cut first, so the suffix stays and the
name never equals the one of the main Service. Context: the root context.
*/}}
{{- define "ostendorf-govue.metricsServiceName" -}}
{{- printf "%s-metrics" (include "ostendorf-govue.fullname" . | trunc 55 | trimSuffix "-") -}}
{{- end -}}

{{/*
The labels that select the pods, as a YAML mapping. They are the selector labels the netpol
helpers and the ServiceMonitor expect. Context: the root context. Turn the output into a map
with "fromYaml".
*/}}
{{- define "ostendorf-govue.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ostendorf-govue.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
The labels of every object, as a YAML mapping: the selector labels plus version, chart and
manager. Context: the root context.
*/}}
{{- define "ostendorf-govue.labels" -}}
{{ include "ostendorf-govue.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
The container ports, as a YAML list: http for service.port and metrics for service.metricsPort.
Both values are required. Context: the root context.
*/}}
{{- define "ostendorf-govue.containerPorts" -}}
{{- $svc := .Values.service | default dict -}}
- name: http
  containerPort: {{ required "service.port is required: copy service.values.yaml of ostendorf-govue" $svc.port | int }}
  protocol: TCP
- name: metrics
  containerPort: {{ required "service.metricsPort is required: copy metrics.values.yaml of ostendorf-govue" $svc.metricsPort | int }}
  protocol: TCP
{{- end -}}

{{/*
The main Service, always ClusterIP, with only the port http. It never carries the metrics port and
never the label app.kubernetes.io/component: metrics. Context: the root context. No namespace.
*/}}
{{- define "ostendorf-govue.service" -}}
{{- $svc := .Values.service | default dict -}}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "ostendorf-govue.fullname" . }}
  labels:
    {{- include "ostendorf-govue.labels" . | nindent 4 }}
spec:
  type: ClusterIP
  ports:
    - name: http
      port: {{ required "service.port is required: copy service.values.yaml of ostendorf-govue" $svc.port | int }}
      targetPort: http
      protocol: TCP
  selector:
    {{- include "ostendorf-govue.selectorLabels" . | nindent 4 }}
{{- end -}}

{{/*
The metrics Service <fullname>-metrics, always ClusterIP, with only the port metrics. Its labels are
the labels of the chart plus app.kubernetes.io/component: metrics, which the ServiceMonitor selects.
The pod selector stays the selector labels. Context: the root context. No namespace.
*/}}
{{- define "ostendorf-govue.metricsService" -}}
{{- $svc := .Values.service | default dict -}}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "ostendorf-govue.metricsServiceName" . }}
  labels:
    {{- include "ostendorf-govue.labels" . | nindent 4 }}
    app.kubernetes.io/component: metrics
spec:
  type: ClusterIP
  ports:
    - name: metrics
      port: {{ required "service.metricsPort is required: copy metrics.values.yaml of ostendorf-govue" $svc.metricsPort | int }}
      targetPort: metrics
      protocol: TCP
  selector:
    {{- include "ostendorf-govue.selectorLabels" . | nindent 4 }}
{{- end -}}

{{/*
One HTTP probe on the container port metrics, shared by the two probes below. Context: a dict with
"path" and "extra", the probe fields of the values. A path or port in "extra" is dropped: govue
serves the probes on the metrics listener.
*/}}
{{- define "ostendorf-govue.probe" -}}
httpGet:
  path: {{ .path }}
  port: metrics
{{- with omit .extra "httpGet" }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{/*
The liveness probe, GET /healthz on the metrics port, plus the fields of probes.liveness.
Context: the root context.
*/}}
{{- define "ostendorf-govue.livenessProbe" -}}
{{- include "ostendorf-govue.probe" (dict "path" "/healthz" "extra" ((.Values.probes | default dict).liveness | default dict)) -}}
{{- end -}}

{{/*
The readiness probe, GET /readyz on the metrics port, plus the fields of probes.readiness.
Context: the root context.
*/}}
{{- define "ostendorf-govue.readinessProbe" -}}
{{- include "ostendorf-govue.probe" (dict "path" "/readyz" "extra" ((.Values.probes | default dict).readiness | default dict)) -}}
{{- end -}}

{{/*
The shared govue env, as a YAML list: ADDR, METRICS_ADDR, LOG_LEVEL, TRUSTED_PROXIES and the
OPERATOR_* names. ADDR and METRICS_ADDR follow service.port and service.metricsPort. A variable
with an empty value is left out. With operatorPages the helper also sets OPERATOR_PAGES=true and
fails the render when one of the five required operator values is empty. Turn the output into a
list with "fromYamlArray" to append the env of the app. Context: the root context.
*/}}
{{- define "ostendorf-govue.env" -}}
{{- $svc := .Values.service | default dict -}}
{{- $op := .Values.operator | default dict -}}
{{- $names := dict "name" "OPERATOR_NAME" "street" "OPERATOR_STREET" "postalCode" "OPERATOR_POSTAL_CODE" "city" "OPERATOR_CITY" "email" "OPERATOR_EMAIL" "country" "OPERATOR_COUNTRY" "phone" "OPERATOR_PHONE" "representative" "OPERATOR_REPRESENTATIVE" "register" "OPERATOR_REGISTER" "vatId" "OPERATOR_VAT_ID" "contentResponsible" "OPERATOR_CONTENT_RESPONSIBLE" "dataProtection" "OPERATOR_DATA_PROTECTION" -}}
{{- $required := list "name" "street" "postalCode" "city" "email" -}}
{{- $optional := list "country" "phone" "representative" "register" "vatId" "contentResponsible" "dataProtection" -}}
{{- if .Values.operatorPages -}}
{{- $missing := list -}}
{{- range $key := $required -}}
{{- if not (trim (toString (get $op $key))) -}}
{{- $missing = append $missing (printf "operator.%s" $key) -}}
{{- end -}}
{{- end -}}
{{- if $missing -}}
{{- fail (printf "operatorPages is true, so these values must not be empty: %s" (join ", " $missing)) -}}
{{- end -}}
{{- end -}}
- name: ADDR
  value: {{ printf ":%d" (required "service.port is required: copy service.values.yaml of ostendorf-govue" $svc.port | int) | quote }}
- name: METRICS_ADDR
  value: {{ printf ":%d" (required "service.metricsPort is required: copy metrics.values.yaml of ostendorf-govue" $svc.metricsPort | int) | quote }}
- name: LOG_LEVEL
  value: {{ .Values.logLevel | default "info" | quote }}
{{- with .Values.trustedProxies }}
- name: TRUSTED_PROXIES
  value: {{ . | quote }}
{{- end }}
{{- if .Values.operatorPages }}
- name: OPERATOR_PAGES
  value: "true"
{{- end }}
{{- range $key := concat $required $optional }}
{{- with trim (toString (get $op $key)) }}
- name: {{ get $names $key }}
  value: {{ . | quote }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
The pod level security context, as a YAML mapping, from podSecurityContext. The value is required,
so a chart that forgot to copy pod.values.yaml fails instead of running without a basis.
Context: the root context.
*/}}
{{- define "ostendorf-govue.podSecurityContext" -}}
{{- toYaml (required "podSecurityContext is required: copy pod.values.yaml of ostendorf-govue" .Values.podSecurityContext) -}}
{{- end -}}

{{/*
The container level security context, as a YAML mapping, from securityContext. The value is
required for the same reason. Context: the root context.
*/}}
{{- define "ostendorf-govue.securityContext" -}}
{{- toYaml (required "securityContext is required: copy pod.values.yaml of ostendorf-govue" .Values.securityContext) -}}
{{- end -}}

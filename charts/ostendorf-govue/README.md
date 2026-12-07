# ostendorf-govue

Library chart with named templates for the chart of a govue app. It renders nothing alone.

## What it does

- Renders the container ports, the main Service and the separate metrics Service.
- Renders the liveness and readiness probe on the metrics port.
- Renders the shared env: `ADDR`, `METRICS_ADDR`, `LOG_LEVEL`, `TRUSTED_PROXIES` and the `OPERATOR_*` names.
- Renders the pod and container security context of the pod basis.
- Renders the names and labels, with the selector labels `ostendorf-netpol` expects.
- Holds the values contract of a ServiceMonitor. The object itself is a reference template, not a helper.
- Tests live in `test-charts/ostendorf-govue/`, see the repository README.

## Install

Add the chart under `dependencies` in the `Chart.yaml` of the consuming chart.

```yaml
dependencies:
  - name: ostendorf-govue
    version: 0.1.0
    repository: oci://ghcr.io/ostendorf-cloud/charts
  - name: ostendorf-netpol
    version: 0.4.0
    repository: oci://ghcr.io/ostendorf-cloud/charts
```

The package is published on release. Until infrastructure issue 8 lands, depend on a `file://` path.

## Contract

- The main listener is `ADDR`, default port 8080, named `http`.
- The metrics listener is `METRICS_ADDR`, port 9090, named `metrics`.
  govue serves `/healthz`, `/readyz` and `/metrics` there.
- There is no admin port.
- The main Service is `<fullname>`, type `ClusterIP`, with only the port `http`.
  It never carries the metrics port and never the label `app.kubernetes.io/component: metrics`.
- The metrics Service is `<fullname>-metrics`, type `ClusterIP`, with only the port `metrics`.
  It carries the labels of the chart plus `app.kubernetes.io/component: metrics`.
  Its pod selector is the selector labels only.
- The type of both Services is written in the helper. No value changes it.
- The selector labels are `app.kubernetes.io/name` (the name, see below) and `app.kubernetes.io/instance` (the release name).
- A name longer than the Kubernetes limit is cut to 63 characters, and a trailing dash is trimmed.
  The metrics name cuts the full name to 55 characters first, so it keeps the suffix and never equals the main name.

### Names

The names follow `helm create`.

- The name is `nameOverride` when set, else the chart name. It is the `app.kubernetes.io/name` label.
- The full name is `fullnameOverride` when set, as it is.
- Else the full name is the release name alone when it contains the name, for example release `burnlink` and name `burnlink`.
- Else the full name is `<release>-<name>`.
- Release `burnlink` with the name `burnlink` renders the Services `burnlink` and `burnlink-metrics`.
- The contains check is a plain substring test, so `myburnlinkapp` and `prod-burnlink` contain `burnlink`.

## Helpers

Every helper takes the root context `.` of the consuming chart.
A helper that renders a YAML mapping needs `fromYaml` to turn its output into a value, one that renders a list needs `fromYamlArray`.

| Helper | Renders |
| --- | --- |
| `ostendorf-govue.name` | `nameOverride` or the chart name, `app.kubernetes.io/name`, cut at 63 characters. |
| `ostendorf-govue.fullname` | `fullnameOverride`, the release name when it contains the name, else `<release>-<name>`. Cut at 63 characters. |
| `ostendorf-govue.metricsServiceName` | `<fullname>-metrics`, with the full name cut at 55 characters first. |
| `ostendorf-govue.selectorLabels` | The labels that select the pods, a mapping. |
| `ostendorf-govue.labels` | The selector labels plus version, chart and manager, a mapping. |
| `ostendorf-govue.containerPorts` | The container ports `http` and `metrics`, a list. |
| `ostendorf-govue.service` | The main Service. |
| `ostendorf-govue.metricsService` | The metrics Service. |
| `ostendorf-govue.livenessProbe` | `GET /healthz` on the port `metrics`, plus the fields of `probes.liveness`. |
| `ostendorf-govue.readinessProbe` | `GET /readyz` on the port `metrics`, plus the fields of `probes.readiness`. |
| `ostendorf-govue.env` | The shared env, a list. |
| `ostendorf-govue.podSecurityContext` | The pod security context, from `podSecurityContext`. |
| `ostendorf-govue.securityContext` | The container security context, from `securityContext`. |

`ostendorf-govue.probe` is the shared part of the two probes. A chart does not call it.
No helper renders a namespace. The release decides it.

## Values

Helm merges and validates a dependency's own values, so the library has no `values.yaml`.
The defaults and the schemas live beside the chart as `<topic>.values.yaml` and `<topic>.schema.json`.
A consuming chart copies the blocks it uses into its `values.yaml` and the properties into its `values.schema.json`.
The helpers read the values at the top level of the consuming chart.

| File | Values |
| --- | --- |
| `name.values.yaml` | `nameOverride`, `fullnameOverride` |
| `service.values.yaml` | `service.port`, `probes` |
| `metrics.values.yaml` | `service.metricsPort`, `metrics.serviceMonitor` |
| `env.values.yaml` | `logLevel`, `trustedProxies`, `operatorPages`, `operator` |
| `pod.values.yaml` | `terminationGracePeriodSeconds`, `podSecurityContext`, `securityContext` |

`service.port` and `service.metricsPort` share the key `service`. Merge the two blocks into one.

| Value | Default | Meaning |
| --- | --- | --- |
| `nameOverride` | `""` | Replaces the chart name in the full name and in the `app.kubernetes.io/name` label. Empty uses the chart name. |
| `fullnameOverride` | `""` | The full name as it is, cut at 63 characters. Empty derives it from the release name and the name. |
| `service.port` | `8080` | The main listener, `ADDR`. Required by the ports, the main Service and the env. |
| `service.metricsPort` | `9090` | The metrics listener, `METRICS_ADDR`. Required by the ports, the metrics Service and the env. |
| `probes.liveness.*` | see file | Fields of the liveness probe. The path and the port are fixed. |
| `probes.readiness.*` | see file | Fields of the readiness probe. The path and the port are fixed. |
| `metrics.serviceMonitor.enabled` | `false` | Read by the reference ServiceMonitor only. |
| `metrics.serviceMonitor.interval` | `""` | Scrape interval. Empty leaves the field out. |
| `metrics.serviceMonitor.labels` | `{}` | Extra labels of the ServiceMonitor. |
| `logLevel` | `info` | `LOG_LEVEL`. |
| `trustedProxies` | `""` | `TRUSTED_PROXIES`, passed on as it is. Empty leaves the variable out. |
| `operatorPages` | `false` | Sets `OPERATOR_PAGES=true` and makes the five required operator values mandatory. |
| `operator.name`, `street`, `postalCode`, `city`, `email` | `""` | `OPERATOR_NAME`, `OPERATOR_STREET`, `OPERATOR_POSTAL_CODE`, `OPERATOR_CITY`, `OPERATOR_EMAIL`. Required with `operatorPages`. |
| `operator.country`, `phone`, `representative`, `register`, `vatId`, `contentResponsible`, `dataProtection` | `""` | `OPERATOR_COUNTRY`, `OPERATOR_PHONE`, `OPERATOR_REPRESENTATIVE`, `OPERATOR_REGISTER`, `OPERATOR_VAT_ID`, `OPERATOR_CONTENT_RESPONSIBLE`, `OPERATOR_DATA_PROTECTION`. Optional. |
| `terminationGracePeriodSeconds` | `30` | govue shuts down within 22 s. The chart sets the field itself. |
| `podSecurityContext` | non root, seccomp `RuntimeDefault` | Rendered as it is. Add `runAsUser`, `runAsGroup` or `fsGroup` where the image needs them. |
| `securityContext` | non root, read only root filesystem, no privilege escalation, drop `ALL`, seccomp `RuntimeDefault` | Rendered as it is. |

- Resources have no default. The app chart sets them.
- Quote an operator value that looks like a number, for example a postal code. The schema expects a string.
- An empty env value leaves its variable out. Only the required operator values fail the render.
- The env covers the shared names only. Database, OIDC, mail and analytics env stay in the app chart.
- A security context is a map that replaces the default as a whole once a chart sets it.
  A value that Helm merges key by key would keep a default key the chart wanted gone.

### Unverified defaults

- The security context, the grace period and the 9090 port are the owner's decisions of issue 18.
  govue itself states none of them. It serves the probes on the metrics listener and shuts down within 22 s.
- A read only root filesystem is an inference: no write to disk was found in govue. An app that writes mounts an `emptyDir`.

## Guards

- `service.port` and `service.metricsPort` are required where a helper uses them.
- `podSecurityContext` and `securityContext` are required.
  A chart that did not copy `pod.values.yaml` fails instead of running without a basis.
- With `operatorPages`, an empty required operator value fails the render. The message names every empty one.

## Use in a chart

The env helper renders a list, so a chart appends its own entries with `fromYamlArray`.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "ostendorf-govue.fullname" . }}
  labels:
    {{- include "ostendorf-govue.labels" . | nindent 4 }}
spec:
  selector:
    matchLabels:
      {{- include "ostendorf-govue.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "ostendorf-govue.labels" . | nindent 8 }}
    spec:
      terminationGracePeriodSeconds: {{ .Values.terminationGracePeriodSeconds }}
      securityContext:
        {{- include "ostendorf-govue.podSecurityContext" . | nindent 8 }}
      containers:
        - name: app
          image: {{ printf "%s:%s" .Values.image.repository .Values.image.tag | quote }}
          ports:
            {{- include "ostendorf-govue.containerPorts" . | nindent 12 }}
          env:
            {{- $env := include "ostendorf-govue.env" . | fromYamlArray }}
            {{- $env = append $env (dict "name" "DATABASE_URL_FILE" "value" "/run/secrets/database-url") }}
            {{- toYaml $env | nindent 12 }}
          livenessProbe:
            {{- include "ostendorf-govue.livenessProbe" . | nindent 12 }}
          readinessProbe:
            {{- include "ostendorf-govue.readinessProbe" . | nindent 12 }}
          securityContext:
            {{- include "ostendorf-govue.securityContext" . | nindent 12 }}
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
```

The Services are one include each, on their own line of a template file.

```yaml
{{ include "ostendorf-govue.service" . }}
```

```yaml
{{ include "ostendorf-govue.metricsService" . }}
```

The reference files are in `test-charts/ostendorf-govue/templates/`:
`deployment.yaml`, `service.yaml`, `service-metrics.yaml`, `servicemonitor.yaml` and `networkpolicy.yaml`.

## ServiceMonitor contract

A ServiceMonitor is a CRD object, and a helper renders no CRD.
The shape is a values contract and a reference template that a chart copies.
It is the contract of `ostendorf-netpol`, see its README.

- `metrics.serviceMonitor.enabled` defaults to `false`. The CRD of the Prometheus Operator is needed only while it is `true`.
- The ServiceMonitor selects the metrics Service by the selector labels plus `app.kubernetes.io/component: metrics`.
  It never selects the main Service.
- The endpoint is fixed: the port `metrics`, path `/metrics`.
- `metrics.values.yaml` and `metrics.schema.json` hold the defaults and the schema.
- The reference template is `test-charts/ostendorf-govue/templates/servicemonitor.yaml`.
  A chart copies it and swaps in its own helper names where it has them.

## Adopt it together with ostendorf-netpol

1. Add both dependencies, copy the values and the schema properties of both charts.
2. Use the govue helpers for the Deployment, the Services and the labels.
3. Write `templates/networkpolicy.yaml` with the netpol helpers.
   Pass the govue selector labels and labels, and the ports from `service.port` and `service.metricsPort`.
4. Open the metrics port for the scraper with `ostendorf-netpol.scraperRule`, from `networkPolicy.scraper.from`.
   The default is the namespace `monitoring`. An empty list fails the render, so the metrics port never opens to every source.
5. Pass the http rule in the `ingress` list as well. A non empty `ingress` list makes `Ingress` a policy type.
6. Keep the target list and the port derivation of the egress rules in the chart, as the netpol README says.

```yaml
{{- $np := .Values.networkPolicy }}
{{- if or (not (hasKey $np "enabled")) $np.enabled }}
{{- $ingress := list
  (include "ostendorf-netpol.ingressRule" (dict "from" $np.ingress.from "port" .Values.service.port) | fromYaml)
  (include "ostendorf-netpol.scraperRule" (dict "from" $np.scraper.from "port" .Values.service.metricsPort) | fromYaml) }}
{{ include "ostendorf-netpol.policy" (dict
  "context" .
  "name" (include "ostendorf-govue.fullname" .)
  "labels" (include "ostendorf-govue.labels" . | fromYaml)
  "selectorLabels" (include "ostendorf-govue.selectorLabels" . | fromYaml)
  "egress" $egress
  "ingress" $ingress) }}
{{- end }}
```

`$egress` is the list of the chart's own egress rules, built as in the netpol README.
The test chart renders the same with no egress target, see `networkpolicy.yaml` there.

## Upgrade notes

- Below 1.0.0 a breaking change of a helper bumps the minor version. Pin the dependency to a minor.
- Breaking: the full name follows `helm create`. A release named like the name now renders the name alone.
  Release `<chart>` rendered `<chart>-<chart>` and renders `<chart>` now. So do the Service names `<fullname>` and `<fullname>-metrics`.
  Renaming a Service replaces it on upgrade. Check anything that addresses the old name.
- A consumer that sets neither override and uses a release name without the chart name renders as before.
- Copy `name.values.yaml` and `name.schema.json` into the consuming chart.
  The helpers read `nameOverride` and `fullnameOverride` at the top level.
  Without the keys the helpers behave as with empty values.
- A chart that moves to this library renames its metrics port to `metrics` on 9090 and sets `METRICS_ADDR=:9090`.

## Uninstall

- The library installs nothing. A consuming chart removes its objects with the release.

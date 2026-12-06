# ostendorf-netpol

Library chart with named templates for a NetworkPolicy that is on by default. It renders nothing alone.

## What it does

- Renders egress and ingress rules from a raw NetworkPolicy peer list and a port.
- Renders the DNS rule, port 53 over UDP and TCP, and fails when its destination is empty.
- Fails the render where a rule with no destination would reopen a port that another switch blocks.
- Renders the ingress rule that admits the metrics scraper to the metrics port, and fails on an empty peer list.
- Renders the policy: the DNS rule, the rules of the chart, then the extra rules of the operator.
- Holds the values contract of a ServiceMonitor. The object itself is a reference template, not a helper.
- Tests live in `test-charts/ostendorf-netpol/`, see the repository README.

## Install

Add the chart under `dependencies` in the `Chart.yaml` of the consuming chart.

```yaml
dependencies:
  - name: ostendorf-netpol
    version: 0.1.0
    repository: oci://ghcr.io/ostendorf-cloud/charts
```

The package is published on release. Until infrastructure issue 8 lands, depend on a `file://` path.

## Values contract

- `networkPolicy.enabled` defaults to `true`.
- `networkPolicy.dns.to` is a raw peer list. The default is CoreDNS: pods labelled `k8s-app=kube-dns` in `kube-system`.
  An empty list fails the render, because an egress policy with no DNS rule stops every lookup.
- `networkPolicy.<target>.to` is a raw peer list for each target the chart opens a port to.
  A peer is a `podSelector`, a `namespaceSelector`, both, or an `ipBlock`.
  An empty list opens the port only, to any destination.
- `networkPolicy.scraper.from` is a raw peer list for the metrics scraper, read only by a chart that calls
  `ostendorf-netpol.scraperRule`. The default is every pod of the namespace `monitoring`, selected by the label
  `kubernetes.io/metadata.name`. An empty list fails the render, because the metrics port would open to every source.
- `networkPolicy.extraEgress` and `networkPolicy.extraIngress` are raw rule lists appended as they are.
  A non empty `extraIngress` makes `Ingress` a policy type.

The files `networkpolicy.values.yaml` and `networkpolicy.schema.json` in this chart hold the defaults and the schema.
A consuming chart copies the `networkPolicy` block into its `values.yaml`.
It copies the schema into its `values.schema.json`, adds one property per target as a `$ref` to `#/definitions/target`,
and sets `additionalProperties` to `false` on `networkPolicy`.
Helm validates the values of a dependency against its own `values.schema.json`.
The fragment describes the root of the consuming chart, so it does not carry that name.

The new keys are additive. A chart that does not copy them and does not call `scraperRule` renders as before.

### Unverified defaults

- The scraper namespace `monitoring` is not verified against a running collector. It is the design default.
- The metrics port 9090 is the default of the app charts. It is not read from a chart.
- Check both against the cluster before a chart relies on them, and override `networkPolicy.scraper.from` where they differ.

## Helpers

Every helper that renders a YAML mapping needs `fromYaml` to turn its output into a value.

| Helper | Input | Output |
| --- | --- | --- |
| `ostendorf-netpol.egressRule` | dict: `to`, `port`, `protocol` (default `TCP`) | one egress rule |
| `ostendorf-netpol.ingressRule` | dict: `from`, `port`, `protocol` (default `TCP`) | one ingress rule |
| `ostendorf-netpol.scraperRule` | dict: `from`, `port` (default `9090`) | one ingress rule for the scraper, fails on an empty `from` |
| `ostendorf-netpol.dnsRule` | dict: `to` | the DNS rule, fails on an empty `to` |
| `ostendorf-netpol.guardPortOnly` | dict: `rules`, `port`, `allowed`, `switch` | nothing, fails on a wide rule |
| `ostendorf-netpol.policy` | dict: `context`, `name`, `labels`, `selectorLabels`, `egress`, `ingress` | the NetworkPolicy |

- A rule with an empty peer list has no `to` or `from` key, so it matches every peer and opens the port only.
- A numeric port renders as a number. Any other port renders as a string, so a named container port stays valid.
- A rule without a port fails the render. A rule without a port would open every port.

### scraperRule

- `from` is the value of `networkPolicy.scraper.from`. `port` is the metrics port of the chart, default `9090`.
- It renders one TCP rule on `port` from the peers in `from`. Turn the output into a rule with `fromYaml`.
- An empty or missing `from` fails the render, unlike `ingressRule`. The rule would admit the metrics port from every source.
- The guard stops an empty list only. A wide peer such as `namespaceSelector: {}` passes and admits every pod.
  That is the operator's choice.
- The helper has no default peers. They live in `networkpolicy.values.yaml`, as the CoreDNS default of `dns.to` does.
- A chart that wants no scraper rule skips the call, as `gitcd-site` does while `networkPolicy.metrics.from` is empty.
- Pass the rule to `policy` in the `ingress` list. A non empty `ingress` list makes `Ingress` a policy type,
  so the chart must pass its own http rule there as well.

```yaml
{{- $ingress = append $ingress (include "ostendorf-netpol.scraperRule" (dict "from" $np.scraper.from "port" .Values.service.metricsPort) | fromYaml) }}
```

### guardPortOnly

- `rules` is a list of dicts with `key` (the target name), `to` (its peer list) and `port`.
- `port` is the guarded port, `allowed` is the value of the switch that lets it open, `switch` is the switch name.
- `allowed` must be a boolean. Any other kind, such as the string `"false"`, fails the render.
- The helper fails when `allowed` is false and a rule on `port` has an empty `to`.
  The message names `networkPolicy.<key>.to` and the switch.
- The guard checks only the `rules` passed to it, and it compares port numbers.
  A port only rule for that port in `extraEgress` gets past it.
  So does a rule on a named port such as `https`.
- Call it inside the policy block of the chart, after the `enabled` check shown below.
- A missing `networkPolicy.enabled` key counts as `true`. Test the key as the example below does.

### policy

- `context` is the root context. `name` and `selectorLabels` are required: an empty selector would select every pod.
- `egress` is the list of the chart's own rules. The order is the DNS rule, `egress`, then `networkPolicy.extraEgress`.
- `ingress` is optional. Passing it, even as an empty list, adds `Ingress` to `policyTypes`. An empty list denies all ingress.
  Without it the policy limits egress only, unless `networkPolicy.extraIngress` holds rules.
- The policy renders nothing while `networkPolicy.enabled` is false.
- No helper renders a namespace. The release decides it.

## ServiceMonitor contract

A ServiceMonitor is a CRD object, and a helper renders no CRD. The shared shape is a values contract and a reference
template that a chart copies, like the `networkPolicy` values.

- `metrics.serviceMonitor.enabled` defaults to `false`.
  A chart needs the ServiceMonitor CRD of the Prometheus Operator only while it is `true`.
- `metrics.serviceMonitor.interval` is a Prometheus duration such as `30s`.
  Empty leaves the field out, so the scrape interval of the Prometheus applies.
- `metrics.serviceMonitor.labels` is a map of extra labels on the ServiceMonitor.
  Use it for the label that the Prometheus selects monitors by.
  They come on top of the labels of the chart. A key that both set takes the value of `labels`.
- There is no admin port. Metrics have their own port, 9090, named `metrics` on the container and on the Service.
- The Service name is part of the contract: `<fullname>-metrics`. It is of type `ClusterIP` and has only the port `metrics`.
  The main Service never exposes the metrics port.
- The label is part of the contract: the metrics Service carries the selector labels of the chart plus
  `app.kubernetes.io/component: metrics`. The main Service never carries that label.
  A ServiceMonitor that selects by it finds nothing when a chart forgets the label.
- The endpoint is fixed: the port `metrics` of that Service, path `/metrics`.
  The ServiceMonitor selects the Service by the selector labels of the chart plus the component label.
- `metrics.values.yaml` and `metrics.schema.json` in this chart hold the defaults and the schema.
  A consuming chart copies the `metrics` block and the schema property, as with `networkPolicy`.
- The reference template is `test-charts/ostendorf-netpol/templates/servicemonitor.yaml`.
  A chart copies it and swaps in its own name, label and selector helpers.
- The reference metrics Service is `test-charts/ostendorf-netpol/templates/service-metrics.yaml`. A chart copies it too.
- The NetworkPolicy must also admit the scraper: call `scraperRule` for the metrics port.
- A govue app gets the Services, the probes and the labels of this contract from
  [`ostendorf-govue`](../ostendorf-govue/README.md).

## Adopt it in a chart

1. Add the dependency and copy the values and the schema, see above.
2. Write `templates/networkpolicy.yaml` and keep the target list and the port derivation in the chart.

```yaml
{{- $np := .Values.networkPolicy }}
{{- if or (not (hasKey $np "enabled")) $np.enabled }}
{{- $targets := list (dict "key" "store" "to" $np.store.to "port" .Values.config.store.port) }}
{{- include "ostendorf-netpol.guardPortOnly" (dict "rules" $targets "port" 443 "allowed" .Values.webhook.allowPublic "switch" "webhook.allowPublic") }}
{{- $egress := list }}
{{- range $targets }}
{{- $egress = append $egress (include "ostendorf-netpol.egressRule" . | fromYaml) }}
{{- end }}
{{ include "ostendorf-netpol.policy" (dict
  "context" .
  "name" (include "mychart.fullname" .)
  "labels" (include "mychart.labels" . | fromYaml)
  "selectorLabels" (include "mychart.selectorLabels" . | fromYaml)
  "egress" $egress) }}
{{- end }}
```

1. Add a helm-unittest suite for the chart's own targets, guard included.

## Upgrade notes

- Below 1.0.0 a breaking change of a helper bumps the minor version. Pin the dependency to a minor.

### Migration: the admin port becomes the metrics port

- The admin port is gone. Metrics have their own port, 9090, instead of 8081.
- Rename the container port and the Service port `admin` to `metrics`, and serve `/metrics` on 9090.
- Move the metrics port off the main Service. Add a `ClusterIP` Service `<fullname>-metrics` with only the port `metrics`.
  Label it with the selector labels of the chart plus `app.kubernetes.io/component: metrics`.
- Select the ServiceMonitor by those labels and scrape the port `metrics`.
- `scraperRule` defaults to port 9090. Pass `port` only where the chart serves metrics elsewhere.
- Rename a chart value such as `service.adminPort` to `service.metricsPort`.

## Uninstall

- The library installs nothing. A consuming chart removes its policy with the release.

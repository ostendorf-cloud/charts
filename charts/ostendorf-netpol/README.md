# ostendorf-netpol

Library chart with named templates for a NetworkPolicy that is on by default. It renders nothing alone.

## What it does

- Renders egress and ingress rules from a raw NetworkPolicy peer list and a port.
- Renders the DNS rule, port 53 over UDP and TCP, and fails when its destination is empty.
- Fails the render where a rule with no destination would reopen a port that another switch blocks.
- Renders the policy: the DNS rule, the rules of the chart, then the extra rules of the operator.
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
- `networkPolicy.extraEgress` and `networkPolicy.extraIngress` are raw rule lists appended as they are.
  A non empty `extraIngress` makes `Ingress` a policy type.

The files `networkpolicy.values.yaml` and `networkpolicy.schema.json` in this chart hold the defaults and the schema.
A consuming chart copies the `networkPolicy` block into its `values.yaml`.
It copies the schema into its `values.schema.json`, adds one property per target as a `$ref` to `#/definitions/target`,
and sets `additionalProperties` to `false` on `networkPolicy`.
Helm validates the values of a dependency against its own `values.schema.json`.
The fragment describes the root of the consuming chart, so it does not carry that name.

## Helpers

Every helper that renders a YAML mapping needs `fromYaml` to turn its output into a value.

| Helper | Input | Output |
| --- | --- | --- |
| `ostendorf-netpol.egressRule` | dict: `to`, `port`, `protocol` (default `TCP`) | one egress rule |
| `ostendorf-netpol.ingressRule` | dict: `from`, `port`, `protocol` (default `TCP`) | one ingress rule |
| `ostendorf-netpol.dnsRule` | dict: `to` | the DNS rule, fails on an empty `to` |
| `ostendorf-netpol.guardPortOnly` | dict: `rules`, `port`, `allowed`, `switch` | nothing, fails on a wide rule |
| `ostendorf-netpol.policy` | dict: `context`, `name`, `labels`, `selectorLabels`, `egress`, `ingress` | the NetworkPolicy |

- A rule with an empty peer list has no `to` or `from` key, so it matches every peer and opens the port only.
- A numeric port renders as a number. Any other port renders as a string, so a named container port stays valid.
- A rule without a port fails the render. A rule without a port would open every port.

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

## Uninstall

- The library installs nothing. A consuming chart removes its policy with the release.

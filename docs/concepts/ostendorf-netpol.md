# ostendorf-netpol library chart

Status: draft for review, issue 2.

## Problem

- Every chart of the organisation needs a NetworkPolicy, on by default, and every chart writes its own.
- `burnlink` and `gitcd-site` already differ in value shape, in the DNS rule and in how an empty destination reads.
- A fix to one policy template reaches no other chart. Four more charts are planned.
- A chart without a policy runs with open egress and open ingress.

## Goals

- One library chart gives every chart the same egress contract. A chart that adopts it renders a policy by default.
- The contract is checkable: a values schema fragment, helm-unittest cases and a render of every helper.
- A render fails only where an empty destination list would reopen a port that another switch blocks.
- A chart keeps its own target list and its own port derivation.
- The library chart is published to ghcr as an OCI chart on release.

## Non goals

- No adoption in `gitcd`, `burnlink`, `ostendorf.dev`, `simon-ostendorf.de`, `qarr`, `wishlist` or `cv`.
  Each gets its own issue.
- No CiliumNetworkPolicy variant.
- No namespace default deny policy. The cluster repository owns that baseline.
- No change to labels, rulesets or settings of this repository.

## Approach

- The library chart `ostendorf-netpol` has `type: library` and holds named templates only.
  Every helper name starts with `ostendorf-netpol.`.
- A library chart renders nothing alone. `test-charts/ostendorf-netpol/` is an application chart that depends on it
  through `file://`. Lint, the schema check, helm-unittest and the kind install test run on that chart.
- The contract, taken from `burnlink`:
  - `networkPolicy.enabled` defaults to `true`.
  - `networkPolicy.dns.to` is a raw peer list with a CoreDNS default. It must not be empty.
    The rule opens port 53 over UDP and TCP.
  - `networkPolicy.<target>.to` is a raw peer list per target. An empty list opens the port only, to any destination.
  - `networkPolicy.extraIngress` and `networkPolicy.extraEgress` are raw rule lists appended as they are.
- The helpers:
  - `ostendorf-netpol.egressRule` and `ostendorf-netpol.ingressRule` render one rule from a peer list and a port.
  - `ostendorf-netpol.dnsRule` renders the DNS rule and fails on an empty peer list.
  - `ostendorf-netpol.guardPortOnly` fails when a rule with no destination opens a port that a switch blocks.
  - `ostendorf-netpol.policy` renders the policy: the DNS rule, the chart's rules, then the extra rules.
- The guard takes the port, the switch value and the switch name as parameters.
  `burnlink` passes 443 and `webhook.allowPublic`.
- Shared values live beside the chart as `networkpolicy.values.yaml` and `networkpolicy.schema.json`.
  A chart copies both into its own `values.yaml` and `values.schema.json`.
  The library has no `values.yaml` or `values.schema.json`. Helm merges and validates those of a dependency,
  so they would reach every consumer under a key of its own.
- A chart keeps its own target list. It turns each target into a rule with `egressRule`, calls the guard,
  and hands the rules to `policy`.

### Decision for gitcd-site

- The ingress policy of `gitcd-site` stays expressible through an ingress parameter of `policy`, not through
  `extraIngress` alone.
- `policy` takes an optional `ingress` list. Passing it, even empty, adds `Ingress` to `policyTypes`.
  An empty list denies all ingress.
- Without the parameter the policy limits egress only, as `burnlink` does. A non empty `extraIngress` also adds `Ingress`.
- `gitcd-site` builds its two rules, http from the ingress controller and metrics from the scraper, with `ingressRule`.
- Reason: `extraIngress` is a value for operators. The ingress rules of a chart need a place that the chart
  controls and tests.
- The adoption moves `gitcd-site` from label maps to raw peer lists. That is a values change of that chart.

### Decision for the scraper and the ServiceMonitor

- Issue 9, approved 2026-12-04.
  Every app serves `/metrics` on the admin port 8081 through govue and names the Service port `admin`.
  The Ingress never routes it. Prometheus needs a ServiceMonitor, and the NetworkPolicy must admit the scraper.
- `ostendorf-netpol.scraperRule` renders one ingress rule: TCP on the admin port, default 8081, from the peers of `from`.
  It builds on `ingressRule`.
- The value is `networkPolicy.scraper.from`, a raw peer list. The default is the namespace `monitoring`,
  selected by the label `kubernetes.io/metadata.name`.
  The default lives in `networkpolicy.values.yaml`, as the DNS default does.
- An empty `from` fails the render. `ingressRule` treats an empty list as any source,
  which would open the admin port to every pod. A chart that wants no scraper rule skips the call.
- A ServiceMonitor is a CRD object, and a helper renders no CRD. The shared shape is a values contract and a reference template.
  - `metrics.serviceMonitor.enabled` (false), `interval` and `labels`, in `metrics.values.yaml` and `metrics.schema.json`.
  - The endpoint is the port `admin` and the path `/metrics`.
  - The reference template is `test-charts/ostendorf-netpol/templates/servicemonitor.yaml`. An app chart copies it.
- Both keys are additive. A chart that copies neither renders as before.
- The namespace `monitoring` and the port 8081 are unverified defaults. An operator overrides them through values.
- Adding the rule and the ServiceMonitor to an app chart is one issue per chart.
  Enabling the monitors belongs to the infrastructure repository.

#### Amendment 2026-12-06, issue 17

- The owner removed the admin port. The metrics port is 9090 and every name is `metrics`.
  The decision above holds with the admin port 8081 read as the metrics port 9090 and the name `admin` read as `metrics`.
- The metrics Service is `<fullname>-metrics`, of type `ClusterIP`, with only the port `metrics`.
  It carries the selector labels of the chart plus `app.kubernetes.io/component: metrics`. The main Service never does.
  The rule holds for every repository.
- The ServiceMonitor endpoint is the port `metrics` of the metrics Service and the path `/metrics`.
  It selects that Service by the selector labels plus the component label.
- The reference templates are `test-charts/ostendorf-netpol/templates/servicemonitor.yaml`
  and `service-metrics.yaml`. An app chart copies them.
- `scraperRule` defaults to port 9090. The 9090 default is as unverified as the 8081 default was.

## Alternatives

- Copy the template into each chart.
  - Dropped: this is the state today. Four more charts mean four more drifting copies, and a fix reaches none.
- A Helm named template repository, a repository of `_helpers.tpl` files that each chart copies.
  - Dropped: it is a copy with extra steps. A library chart already is that package, with versions and a registry.
- A Kyverno policy that generates a NetworkPolicy per namespace.
  - Dropped: the policy would live outside the chart. A chart could not name its own targets or test them.
- One fixed NetworkPolicy template in the library, no helpers.
  - Dropped: a library chart cannot render objects. Target lists and port derivation differ per chart.
- A ServiceMonitor helper in the library.
  - Dropped: a ServiceMonitor is a CRD object, and a helper renders no CRD.
- A PodMonitor variant.
  - Left out: the apps expose a Service port named `metrics`. Add it when a workload has no Service.

## Open questions

- Package name and permission on ghcr. The `charts` repository name and the package permission follow
  infrastructure issue 8. The publish job pushes to `ghcr.io/ostendorf-cloud/charts/ostendorf-netpol` and fails until then.
- `gitcd-site` renders no DNS rule while Umami is off. The library always renders one.
  Next step: decide in the `gitcd` adoption issue.
- Does a target need a protocol other than TCP? The rule helpers take a `protocol`, default TCP.
  Next step: confirm at the first adoption.
- Does the kind CNI enforce NetworkPolicy? The install test checks that the policy applies to a running pod.
  It does not check that traffic is blocked. Next step: add a traffic probe once enforcement is confirmed.
- Which namespace and labels does the collector of the cluster use?
  The default `monitoring` is unverified. Next step: check it against the cluster at the first app adoption.
- The app charts differ today. `gitcd-site` reads `networkPolicy.metrics.from` and renders no rule while it is empty.
  `more.ostendorf.link` and `ostendorf.tech` read `networkPolicy.metrics.namespaceSelector` and `podSelector`.
  Next step: each adoption issue maps its key to `networkPolicy.scraper.from`
  and decides whether the default `monitoring` applies.
- addlicense skips `.tpl` files, so the helper file carries no checked header.
  Next step: the deviation in `AGENTS.md` stays until the tool supports the extension.

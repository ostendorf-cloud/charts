# Move the old charts into this repository

Status: draft for review, issues 22, 23 and 24.

## Problem

- 47 charts live in a temporary `old_charts` checkout. The infrastructure helm module reads them from there.
- Only `http-route` is moved. The other charts have no OCI package, no release and no checked contract.
- Most of them have no README, no `ci/` values set, no values schema and no license header. Only three have tests.
- Several charts repeat the same shape: self hosted web apps, KubeVirt VMs, OpenBao secret wrappers.

## Goals

- Every chart that infrastructure installs exists as an OCI chart under `oci://ghcr.io/ostendorf-cloud/charts` at 0.1.0.
- A move changes no rendered object.
- Charts with a shared shape end up as one chart each, with a render comparison per migrated app.
- A chart that an upstream chart replaces is dropped, after one database or app has moved and rendered the same.
- The infrastructure helm module reads no `old_charts` checkout.

## Non goals

- No change to the infrastructure repository from here.
- No contract work in the move itself: `ostendorf-netpol`, the metrics port 9090 and tests for every `fail` follow per chart.
- No change of ghcr settings. Infrastructure issue 8 owns the package permission.
- No merge of `rustdesk`, `unifi-os-server` and `zigbee-proxy`. Their ports, privileges and networks differ too much.

## Approach

- Result of the assessment of 46 charts, next to the already moved `http-route`:
  - 30 migrate as is.
  - 9 migrate after generalizing.
  - 1 is replaced by upstream: `postgres-cluster` by `cloudnative-pg/cluster`.
  - 6 are dropped: `image-pull-secret`, `kubernetes-access`, `namespaces`, `runtime-classes`, `storage-classes`, `headlamp-access`.
- Order:
  1. Issue 22: move the 39 charts unchanged, one release-me component each, release 0.1.0.
  2. Infrastructure switches from `charts_path` to `charts_registry` and drops the pins of the dropped charts.
  3. Contract work per chart as minor releases.
  4. Issue 23: `web-app` takes librespeed, mealie, paperless, opencloud and media-app. `kubevirt-vm` takes home-assistant and truenas. `openbao-secret` takes harbor-config.
  5. Issue 24: `postgres-cluster` moves to the upstream chart.
- The generalized charts keep their release names. Only the chart changes. Object names, above all PVC names, must render unchanged.
- A shared ExternalSecret or ServiceMonitor helper would break the rule that a helper renders no CRD. A values contract plus a reference template stays the pattern.
- Charts whose metrics port belongs to an operator or upstream chart record an exception: `dragonfly-instance`, `keycloak`, `otel-collectors`, `victoria-stack`, `kubevirt`.
- A NetworkPolicy covers only the pod network of a KubeVirt VM, not its bridged VLAN interface.

## Alternatives

- bjw-s `app-template` for the self hosted apps. Rejected as the default: every release would repeat the netpol and metrics contract in its own values.
- Keep every old chart as its own component without generalizing. Rejected: 39 near identical app charts carry 39 copies of each fix.
- Typed OpenTofu resources for charts that render a few objects. Open, see below.

## Open questions

- Is the Keycloak login for Headlamp on in production, so `headlamp-access` can go? Owner.
- Does `postgres-cluster` need a 0.1.0 release for the transition? Owner and the infrastructure session.
- Gotenberg in `web-app`: exception to the metrics rule, or no ServiceMonitor? Owner, issue 23.
- opencloud: L4 scraper access to the debug port, or keep the Cilium L7 rule? Owner, issue 23.
- `http-route`: one release per app, or a library helper used by `web-app`? Needs an ADR, issue 23.
- Is 39 release components the intended load, or should rarely changed config charts become typed OpenTofu resources? Owner.

# Move the old charts into this repository

Status: the move of issue 22 is done. Issues 23 and 24 are open. The assessment below is the original record.

## Problem

Original assessment, kept as the record:

- 47 charts lived in a temporary `old_charts` checkout. The infrastructure helm module read them from there.
- Only `http-route` was moved. The other charts had no OCI package, no release and no checked contract.
- Most of them had no README, no `ci/` values set, no values schema and no license header. Only three had tests.
- Several charts repeat the same shape: self hosted web apps, KubeVirt VMs, OpenBao secret wrappers.

Current state:

- 40 charts are moved, each with a `<chart>/v0.1.0` tag. PR 60 closed the move, with nine releases in its last group.
- The charts are published to ghcr.
- The owner confirmed the anonymous pull of `web-app` 0.1.0.
- The contract work, the generalizing and the switch of infrastructure are still open.

## Goals

- Every chart that infrastructure installs exists as an OCI chart under `oci://ghcr.io/ostendorf-cloud/charts` at 0.1.0.
- A move changes no rendered object.
  The one exception is `device-monitoring`, see Decisions.
- Charts with a shared shape end up as one chart each, with a render comparison per migrated app.
- A chart that an upstream chart replaces is dropped, after one database or app has moved and rendered the same.
- The infrastructure helm module reads no `old_charts` checkout.

## Non goals

- No change to the infrastructure repository from here.
- No contract work in the move itself: `ostendorf-netpol`, the metrics port 9090 and tests for every `fail`
  follow per chart.
- No change of ghcr settings. Infrastructure issue 8 owns the package permission.
- No merge of `rustdesk`, `unifi-os-server` and `zigbee-proxy`. Their ports, privileges and networks differ too much.

## Approach

- Result of the assessment of 46 charts, next to the already moved `http-route`:
  - 31 migrate as is, `postgres-cluster` among them as its own chart (owner decision 2026-12-06, issue 24).
  - 9 migrate after generalizing.
  - 6 are not migrated: `image-pull-secret`, `kubernetes-access`, `namespaces`, `runtime-classes`,
    `storage-classes`, `headlamp-access`.
    Infrastructure issue 55 tracks `headlamp-access` and `postgres-cluster`.
- Order:
  1. Issue 22: move the 40 charts unchanged, one release-me component each, release 0.1.0. Done.
     `device-monitoring` is the one chart whose content changed in the move.
     It ships no device data, and snmp modules come from `snmp.modules`.
     It is a breaking release, v0.2.0, released 2026-12-06 in PR 70.
  2. Infrastructure switches from `charts_path` to `charts_registry` and drops the pins of the dropped charts.
  3. Contract work per chart as minor releases.
  4. Issue 23: `web-app` takes librespeed, mealie, paperless, opencloud and media-app.
     `kubevirt-vm` takes home-assistant and truenas. `openbao-secret` takes harbor-config.
  5. Issue 24: `postgres-cluster` stays its own chart and moved in issue 22.
- The generalized charts keep their release names. Only the chart changes.
  Object names, above all PVC names, must render unchanged.
- A shared ExternalSecret or ServiceMonitor helper would break the rule that a helper renders no CRD.
  A values contract plus a reference template stays the pattern.
- Charts whose metrics port belongs to an operator or upstream chart record an exception:
  `dragonfly-instance`, `keycloak`, `otel-collectors`, `victoria-stack`, `kubevirt`.
- A NetworkPolicy covers only the pod network of a KubeVirt VM, not its bridged VLAN interface.

## Alternatives

- bjw-s `app-template` for the self hosted apps. Rejected as the default: every release would repeat
  the netpol and metrics contract in its own values.
- Keep every old chart as its own component without generalizing.
  Rejected: 40 near identical app charts carry 40 copies of each fix.
- Typed OpenTofu resources for charts that render a few objects. Not pursued, see Decisions.

## Decisions

Owner decision 2026-12-06, issue 23:

- Gotenberg in `web-app` records an exception to the metrics rule.
- opencloud uses the L4 scraper rule for the debug port. The Cilium L7 rule goes.
- `http-route` becomes a library helper that `web-app` uses.
- All 40 charts stay release-me components.

Owner decision 2026-12-06, issue 22:

- `device-monitoring` ships no device data.
- All charts stay generic.
- A scan of the other moved charts for site or device data is offered to the owner. It is still open.

## Open questions

- The released application chart `http-route/v0.1.0` stays as a tag and an OCI package once `http-route`
  becomes a library helper. The ADR must say how this is handled.
- A library helper renders no CRD, and `http-route` renders an `HTTPRoute`. How do the two fit? Needs an ADR, issue 23.

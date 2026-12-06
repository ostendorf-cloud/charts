# charts

Shared Helm charts of the ostendorf.cloud projects. A library chart holds named templates
and no installable objects. Application charts in other repositories include its helpers.
An application chart here is installable and is consumed through its OCI package.

The global baseline already applies here and is not repeated below.

## Layout

- A library chart in `charts/<name>/` has `Chart.yaml` with `type: library`,
  `templates/` with only `_*.tpl` helper files, and its own `README.md`.
- A library chart has no `values.yaml` or `values.schema.json`, because Helm merges and validates a dependency's
  own. Shared values live beside it as `<topic>.values.yaml` and `<topic>.schema.json`, and a consumer copies them.
- `test-charts/<name>/` is an application chart that depends on `charts/<name>/` through a
  `file://../../charts/<name>` dependency. A library chart renders nothing alone, so this is
  where it is linted, rendered and unit tested.
- `test-charts/<name>/tests/` holds the helm-unittest suites.
- `test-charts/<name>/ci/*.yaml` are extra values sets. Lint and the schema check run every one.
- `charts/<name>/` with `type: application` is an installable chart, for example `http-route`. It has its own
  `values.yaml`, `templates/`, `README.md`, `tests/` and `ci/*.yaml`, and needs no test chart.
- An application chart has required values, so lint, render and unit tests run only with its `ci/*.yaml` sets.
- `Taskfile.yaml` holds the checks. `mise.toml` pins every tool.

## Commands

```sh
mise install
task check
```

- `task check` runs the checks one after another. CI calls the small tasks, one job each.
- The remote include of `lint:agents-md` needs `--trusted-hosts github.com` without a terminal and in CI.
- The Helm targets skip a missing `charts/` or `test-charts/` directory, so they pass on an empty tree.

## Chart rules

- A helper name starts with the chart name, so two library charts never collide.
- A library helper renders no namespace and no CRD. An application chart renders its own objects.
  The exception is `ostendorf-http-route`, which renders the `HTTPRoute` for a namespace its caller passes (ADR 0002).
- A helper that offers a choice documents its values under the chart's `README.md`.
- Every helper has a helm-unittest case in a test chart, and every render-time `fail` has a
  must-fail case. An application chart tests its own templates in its `tests/`. See `helm-chart`.
- A chart's `Chart.yaml` version and its changelog belong to release-me. Never edit them by hand.
- A published chart is an OCI artifact on ghcr. `publish.yaml` pushes the chart a published release tag names.
- Open: the ghcr package of `charts/ostendorf-netpol` needs the repository name and package permission of
  infrastructure issue 8. Until then the push fails. Never change settings from here.

## NetworkPolicy contract

- `ostendorf-netpol` is the NetworkPolicy library. A policy is on by default in every chart that adopts it.
- Values: `networkPolicy.enabled` (true), `networkPolicy.dns.to` (raw peers, CoreDNS default, never empty),
  `networkPolicy.<target>.to` (raw peers, empty opens the port only), `networkPolicy.extraIngress` and `extraEgress`.
- A render fails only where an empty `to` would reopen a port that another switch blocks, through `guardPortOnly`.
- Egress is always a policy type. `Ingress` joins when the chart passes an `ingress` list or `extraIngress` has rules.
- `scraperRule` admits the metrics port (9090) from `networkPolicy.scraper.from`, default the namespace `monitoring`.
  An empty list fails the render. The ServiceMonitor is a values contract in `metrics.values.yaml` plus a reference
  template in the test chart, never a helper, because a helper renders no CRD.
- There is no admin port. Metrics have their own ClusterIP Service `<fullname>-metrics` with only the port `metrics`,
  labelled with the selector labels plus `app.kubernetes.io/component: metrics`. The main Service never carries that label.
- A chart keeps its own target list and port derivation. The README of the chart shows how to adopt it.
- The concept and its decisions are in `docs/concepts/ostendorf-netpol.md`.

## Workflows

- `checks.yaml` runs one job per task. `dco.yaml` and `codeql.yaml` call the shared workflows.
- `chart-install` runs `scripts/test-chart-install.sh`: every test chart in a kind cluster with
  `helm install --wait`, once per `ci/*.yaml` values set. It needs Docker and is not part of `task check`.
- The `license` job checks the header of every YAML file under `charts/` and `test-charts/` and of
  `Taskfile.yaml`. A template file of a test chart or an application chart carries the header inside a Go template comment.
- `release.yaml` runs release-me, `renovate.yaml` runs Renovate. Both use the apps of the organisation.
- `publish.yaml` pushes the packaged chart to ghcr when a release is published. The release tag
  `<chart>/v<version>` names the chart, so a second chart needs no step there.
- Every chart is released on its own, one release-me component per chart, as in the images repository.
- The tags `v0.1.0` and `v0.2.0`, their releases, their OCI charts and the root `CHANGELOG.md` stay.
  Other repositories use them. Never delete or move them. The component `ostendorf-netpol` starts at 0.3.0.
- Every `task` call in CI passes `--trusted-hosts github.com`, because of the remote include.
- A new chart adds a component with its path and its `Chart.yaml` under the helm updater to `release-me.yaml`.
- Decisions are recorded under `docs/adr`. Concept docs are under `docs/concepts`.
- `charts/http-route` depends on `ostendorf-http-route` through `file://`. `helm:deps` and `publish.yaml` build it.

## Deviations

- Helper files (`_*.tpl`) carry no checked license header. addlicense 1.2.0 skips `.tpl` files
  without an error. The `license` job lists them anyway, so the check starts once the tool
  supports the extension.

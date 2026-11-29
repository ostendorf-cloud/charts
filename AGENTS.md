# charts

Shared Helm library charts of the ostendorf.cloud projects. A library chart holds named templates
and no installable objects. Application charts in other repositories include its helpers.

The global baseline already applies here and is not repeated below.

## Layout

- `charts/<name>/` is one library chart: `Chart.yaml` with `type: library`, `values.yaml`,
  `templates/` with only `_*.tpl` helper files, and its own `README.md`.
- `test-charts/<name>/` is an application chart that depends on `charts/<name>/` through a
  `file://../../charts/<name>` dependency. A library chart renders nothing alone, so this is
  where it is linted, rendered and unit tested.
- `test-charts/<name>/tests/` holds the helm-unittest suites.
- `test-charts/<name>/ci/*.yaml` are extra values sets. Lint and the schema check run every one.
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
- A helper renders no namespace and no CRD.
- A helper that offers a choice documents its values under the chart's `README.md`.
- Every helper has a helm-unittest case in a test chart, and every render-time `fail` has a
  must-fail case. See `helm-chart`.
- A chart's `Chart.yaml` version and its changelog belong to release-me. Never edit them by hand.
- A published chart is an OCI artifact on ghcr. The publish job arrives with the first library chart.

## Workflows

- `checks.yaml` runs one job per task. `dco.yaml` and `codeql.yaml` call the shared workflows.
- The `license` job checks the header of every YAML file under `charts/` and `test-charts/` and of
  `Taskfile.yaml`.
- `release.yaml` runs release-me, `renovate.yaml` runs Renovate. Both use the apps of the organisation.
- Every `task` call in CI passes `--trusted-hosts github.com`, because of the remote include.
- No `docs/adr` or `docs/concepts` exists until a record needs one.

## Deviations

- Helper files (`_*.tpl`) carry no checked license header. addlicense 1.2.0 skips `.tpl` files
  without an error. The `license` job lists them anyway, so the check starts once the tool
  supports the extension.

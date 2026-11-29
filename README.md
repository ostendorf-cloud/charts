# charts

Shared Helm library charts of the ostendorf.cloud projects.

## What it does

- Holds library charts: named templates that application charts include instead of copying.
- Lints, renders and unit tests each library chart through a test chart that depends on it.
- Releases through release-me. The first library chart adds its `Chart.yaml` to `release-me.yaml`.

## Install

- A chart that uses a library chart lists it under `dependencies` in its `Chart.yaml`.
- Publishing to ghcr arrives with the first library chart. Until then no chart is published.

## Use

- Each library chart documents its helpers and values in its own `README.md` under `charts/<name>/`.
- A chart includes a helper with `include` in its templates, as with any named template.

## Development

- Install the pinned tools:

  ```sh
  mise install
  ```

- Run every check:

  ```sh
  task check
  ```

- List the individual checks:

  ```sh
  task --list
  ```

Layout:

- `charts/<name>/` is one library chart.
- `test-charts/<name>/` is an application chart that depends on it through a `file://` path.
- `test-charts/<name>/tests/` holds the helm-unittest suites.
- `test-charts/<name>/ci/*.yaml` are extra values sets that lint and the schema check also cover.

Releases are driven by release-me.
Merging a release pull request tags the release.
`CHANGELOG.md` is generated and never edited by hand.

## License

Apache License 2.0, see [LICENSE](LICENSE).

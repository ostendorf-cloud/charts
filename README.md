# charts

Shared Helm charts of the ostendorf.cloud projects.

## What it does

- Holds library charts: named templates that application charts include instead of copying.
- Holds installable application charts, for example `http-route`, an HTTPRoute with optional redirects.
- Lints, renders and unit tests each library chart through a test chart that depends on it.
- Lints, renders and unit tests each application chart in place, with its `ci/*.yaml` values sets.
- Releases through release-me, one component per chart, tagged `<chart>/v<version>`.
- Pushes the released chart to ghcr as an OCI chart when a release is published.

## Install

- A chart that uses a library chart lists it under `dependencies` in its `Chart.yaml`.
- The package path is `oci://ghcr.io/ostendorf-cloud/charts`. It works once the package permission of
  infrastructure issue 8 exists. Until then depend on a `file://` path.

## Use

- Each chart documents its helpers or values in its own `README.md` under `charts/<name>/`.
- A chart includes a helper with `include` in its templates, as with any named template.

### ostendorf-netpol

- A NetworkPolicy that is on by default in every chart that adopts it.
- `networkPolicy.enabled` is `true`. `networkPolicy.dns.to` is a raw peer list with a CoreDNS default and is never empty.
- `networkPolicy.<target>.to` is a raw peer list per target. An empty list opens the port only, to any destination.
- `networkPolicy.extraIngress` and `networkPolicy.extraEgress` are raw rule lists appended as they are.
- The render fails only where an empty list would reopen a port that another switch blocks.
- To adopt it, add the dependency, copy the values and the schema fragment, and render the policy with
  `ostendorf-netpol.policy`. See [the chart README](charts/ostendorf-netpol/README.md) and
  [the concept](docs/concepts/ostendorf-netpol.md).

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

- `charts/<name>/` is one library chart, or an installable application chart when its `Chart.yaml` says `type: application`.
- `test-charts/<name>/` is an application chart that depends on a library chart through a `file://` path.
- `test-charts/<name>/tests/` holds the helm-unittest suites.
- `test-charts/<name>/ci/*.yaml` are extra values sets that lint and the schema check also cover.
- `scripts/test-chart-install.sh` installs every test chart into a kind cluster. CI runs it as `task test:chart-install`.

Releases are driven by release-me.
Merging a release pull request tags the release.
`CHANGELOG.md` is generated and never edited by hand.

## License

Apache License 2.0, see [LICENSE](LICENSE).

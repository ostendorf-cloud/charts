# 0002 Keep http-route installable on top of the ostendorf-http-route library

Status: accepted
Date: 2026-12-06

Supersedes: [0001](0001-http-route-library-helper.md)

Concept: [Move the old charts into this repository](../concepts/charts-migration.md)

## Context

- `web-app` must publish its Service through the same route logic as `http-route`.
- An application chart cannot be reused by another chart.
- `http-route/v0.1.0` is released and published as an OCI package on ghcr.
- Upstream charts that ship only an Ingress, or no route at all, need an installable chart for their `HTTPRoute`.
- `AGENTS.md` says a library helper renders no namespace and no CRD.
- The ghcr package permission of a new chart is set in the infrastructure repository, never from here.

## Decision

`ostendorf-http-route` is a library chart that `web-app` uses, and `http-route` stays an installable chart on top of it.

- The library helpers render the `HTTPRoute` and the `<name>-redirect` route, with the guards of the former templates.
- The `HTTPRoute` is the purpose of the library, so it is a deliberate exception to the no CRD rule.
- `charts/http-route` depends on the library through `file://../ostendorf-http-route`.
  Its templates only include the helpers, and it renders the same objects as before.
- The library is its own release-me component and starts at 0.1.0.
- Nothing is deleted. The release `http-route/v0.1.0` stays.

## Consequences

- One route implementation serves `web-app`, `http-route` and every later consumer.
- The application chart depends on the library, so a library change needs a release of both charts.
- The published `http-route` package must carry the library, so the publish step builds the dependency.
- The CRD exception weakens the library rule and stays.
- The new library name means a new ghcr package and a new package permission in the infrastructure repository.
- Helper output is text, so a consumer template must include it correctly.
- The library needs a test chart under `test-charts/ostendorf-http-route/` with a case per render and per `fail`.

## Alternatives

- A library only.
  Rejected: an upstream chart without a route could not install it.
- An application chart only.
  Rejected: `web-app` could not reuse it.
- A copy of the template in every chart.
  Rejected: the template is duplicated and each fix is repeated.

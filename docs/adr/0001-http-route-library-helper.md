# 0001 Render the HTTPRoute from a library helper

Status: proposed
Date: 2026-12-06

Concept: [Move the old charts into this repository](../concepts/charts-migration.md)

## Context

- `charts/http-route` is an application chart. It renders an `HTTPRoute` and an optional `<name>-redirect` route.
- `http-route` is released as `http-route/v0.1.0` and published as an OCI package on ghcr.
- `web-app` must publish its Service through the same route logic.
- An application chart cannot be reused by another chart.
- `AGENTS.md` says a library helper renders no namespace and no CRD.
- The ghcr package permission of a new chart is set in the infrastructure repository, never from here.

## Decision

`http-route` becomes the library chart `ostendorf-http-route`, and `web-app` includes its helper from its own template file.

- The helper renders the `HTTPRoute` and the redirect route, with the guards of the current templates.
- The `HTTPRoute` is the whole purpose of the helper, so this is a deliberate exception to the no CRD rule.
- One implementation replaces a copy in every chart.
- The ServiceMonitor stays a values contract plus a reference template, as in `ostendorf-netpol`.
- The library is its own release-me component and starts at 0.1.0.
- The application chart `charts/http-route` and its component are removed.
- The release `http-route/v0.1.0` is deleted last, with the tag and the ghcr package version.
  It is deleted only after the library is merged, with no consumer pinning it, and after a second owner confirmation.

## Consequences

- One route implementation serves `web-app` and every later consumer.
- The exception weakens the library rule, and `AGENTS.md` needs an amendment.
- Consumers of the old OCI chart break once `http-route/v0.1.0` is deleted.
- The new name means a new ghcr package and a new package permission setting in the infrastructure repository.
- Helper output is text, so a consumer template must include it correctly, for example through `include` and `nindent`.
- The helper needs a test chart under `test-charts/ostendorf-http-route/` with a case per render and per `fail`.

## Alternatives

- A values contract plus a reference template copied per chart.
  Rejected: the template is duplicated in every chart and each fix is repeated.
- Keep `http-route` an application chart.
  Rejected: `web-app` could not reuse it, which goes against the owner decision of issue 23.
- Keep the name and change the type to library.
  Rejected: the existing OCI package would hold an uninstallable chart and break pinned users.

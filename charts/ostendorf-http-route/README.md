# ostendorf-http-route

Library chart with named templates that render the `HTTPRoute` of an application and the route for its old names.
It renders nothing alone.

## What it does

- Renders one `HTTPRoute` that attaches to the listener `https-<hostname>` of every hostname.
- Picks the public or the private Gateway per hostname.
- Sends every path to one Service and port, with exceptions per path.
- Can put the Gateway's ExternalAuth filter in front of the Service.
- Can answer old names with a redirect to one of the hostnames, in a second route `<name>-redirect`.
- Keeps every guard of the former `http-route` templates. A wrong value fails the render.
- Tests live in `test-charts/ostendorf-http-route/`, see the repository README.

## CRD exception

- `HTTPRoute` is a CRD, and a library helper renders no CRD as a rule.
- This library is the deliberate exception, recorded in `docs/adr/0002-http-route-library-and-application-chart.md`.
- One implementation of the route replaces a copy in every chart.

## Install

Add the chart under `dependencies` in the `Chart.yaml` of the consuming chart.

```yaml
dependencies:
  - name: ostendorf-http-route
    version: 0.1.0
    repository: oci://ghcr.io/ostendorf-cloud/charts
```

The package is published on release. A chart in this repository depends on a `file://` path, as `charts/http-route` does.

## Helpers

| Helper | Renders |
| --- | --- |
| `ostendorf-http-route.httproute` | The `HTTPRoute` of the application. |
| `ostendorf-http-route.redirect` | The route `<name>-redirect`, or nothing while `route.redirects` is empty. |
| `ostendorf-http-route.authFilter` | The ExternalAuth filter. The route helper includes it. A chart rarely calls it. |

The route helpers take a dict.

| Key | Meaning |
| --- | --- |
| `name` | Name of the route, required. The redirect route is named `<name>-redirect`. |
| `namespace` | Namespace of the route. Pass `.Release.Namespace`. |
| `route` | The route values described below. |

The helpers render the namespace they are given. They never read `.Release` or `.Values` themselves.

```yaml
{{ include "ostendorf-http-route.httproute" (dict "name" .Values.name "namespace" .Release.Namespace "route" .Values) }}
```

A consumer keeps the route values wherever it likes, for example under a key `route`, and passes that map.
The helper output is text, so a consumer file holds one include per route.
Put the include on its own line, or add `nindent` when it sits inside another document.
`authFilter` takes the `auth` map as its context.

## Route values

`http-route.values.yaml` holds the defaults and `http-route.schema.json` the shared schema.
No helper reads them. A consumer copies them, because Helm merges and validates a dependency's own files.

| Value | Default | Meaning |
| --- | --- | --- |
| `hostnames` | none, required | List of `name` and optional `public`. A public name attaches to `gateway.publicName`. |
| `service` | none, required | Service in the release namespace. |
| `port` | none, required | Port of the Service. |
| `pathPorts` | `{}` | Exact path to another port of the same Service, for example `/upload: 8081`. |
| `pathPrefixes` | `[]` | Limits the route to these prefixes. Any other path gets a 404 from the Gateway. |
| `blockedPaths` | `[]` | Exact paths that answer a 302 to `/` instead of reaching the Service. |
| `auth.enabled` | `false` | Puts the ExternalAuth filter in front of every rule that reaches the Service. |
| `auth.service`, `auth.namespace`, `auth.port` | `oauth2-proxy`, `keycloak`, `80` | The auth backend. |
| `redirects` | `[]` | Old names, each with `name` and optional `public`. |
| `redirectTarget` | `""` | One of the hostnames. Required when `redirects` is set. |
| `redirectStatusCode` | `302` | Status code of the redirect route. Only the numbers 301 and 302 are accepted. |
| `gateway.privateName`, `gateway.publicName`, `gateway.namespace` | `private`, `public`, `gateway-api` | The Gateways the route attaches to. |

## Guards

- `hostnames` is required, and every hostname has a `name`.
- `auth.enabled` and `pathPrefixes` cannot be combined.
- A blocked path starts with a slash and is not `/` alone.
- A blocked path is not in `pathPorts`, and not an oauth2-proxy path on an auth route.
- A path prefix starts with a slash.
- `redirectTarget` is one of the hostnames, and a redirect name is not a hostname.
- `redirectStatusCode` is the number 301 or 302. A consumer that skips its schema is still covered by the guard.
- The Service, the port, the auth backend and the Gateway values are required where they are used.

## Upgrade notes

- The values keep the names of the former `http-route` chart, so the application chart renders the same objects as before.
- A consumer needs the Gateway API CRDs and the gateway chart with the listeners in its cluster.

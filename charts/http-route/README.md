# http-route

Application chart that renders an `HTTPRoute` publishing one Service through its listener on the shared Gateway.
It installs into the namespace of the application.

## What it does

- Attaches the route to the listener `https-<hostname>`, dots replaced by hyphens, of every hostname.
- Picks the public or the private Gateway per hostname.
- Sends every path to one Service and port, with exceptions per path.
- Can put the Gateway's ExternalAuth filter in front of the Service.
- Can answer old names with a redirect to one of the hostnames, in a second route.
- Its templates only include the helpers of the library chart `ostendorf-http-route`, a `file://` dependency.
  The helpers and their guards are documented in the README of that chart.
- Tests live in `charts/http-route/tests/`. The values sets in `ci/` are linted and rendered by the checks.

## Install

The package is published on release as an OCI chart.

```sh
helm install demo oci://ghcr.io/ostendorf-cloud/charts/http-route \
  --namespace demo \
  --values values.yaml
```

The Gateway API CRDs and the gateway chart with the listeners have to exist in the cluster.

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `name` | none, required | Name of the route. |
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

## Redirects

- A second route `<name>-redirect` answers every path on each name in `redirects`.
- The redirect goes to the same path on `redirectTarget`, with the query kept.
- The status code is `redirectStatusCode`: 302 by default, 301 for a permanent move.
  `values.schema.json` rejects any other value, and so does a guard in the template.
- `blockedPaths` keeps its fixed 302.
- The redirect sets no scheme on purpose. The comment in `templates/redirect.yaml` gives the reason.
- Each name needs a listener of its own in the gateway chart.
- A name cannot be a hostname of the route and a redirect at once.

## Auth

- With `auth.enabled` the paths `/oauth2`, `/ping`, `/ready` and `/robots.txt` go to the auth Service without the filter.
- Every other rule that reaches the Service carries the filter.
- The auth Service is in another namespace. A ReferenceGrant there has to admit the route.
- `auth.enabled` and `pathPrefixes` cannot be combined, and the render fails.

## Blocked paths

- Each path gets a rule of its own that answers 302 to `/` on the requested host.
- A path starts with a slash and is not `/` alone.
- A path cannot also be in `pathPorts`.
- With auth on, `/ping`, `/ready` and `/robots.txt` cannot be blocked.

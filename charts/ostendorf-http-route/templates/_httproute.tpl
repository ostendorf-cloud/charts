{{- /*
The Gateway's ExternalAuth filter (ADR 52), added to every rule that reaches
the application. Envoy asks oauth2-proxy about the request with its Host, path,
cookie and forwarding headers, forwards it on a 200, and hands any other answer,
the redirect to Keycloak included, to the client. The identity headers of an
allowed answer go on to the application.

Context: the auth values map, with service, namespace and port.
*/ -}}
{{- define "ostendorf-http-route.authFilter" -}}
filters:
  - type: ExternalAuth
    externalAuth:
      protocol: HTTP
      backendRef:
        name: {{ required "auth.service is required" .service | quote }}
        namespace: {{ required "auth.namespace is required" .namespace | quote }}
        port: {{ required "auth.port is required" .port | int }}
      http:
        {{- /*
        Host, path and Authorization always go along. X-Forwarded-Host is left
        out: Envoy never sets it, so only a client could.
        */}}
        allowedHeaders:
          - cookie
          - x-forwarded-proto
        allowedResponseHeaders:
          - x-auth-request-user
          - x-auth-request-email
          - x-auth-request-preferred-username
          - x-auth-request-groups
{{- end -}}

{{- /*
The HTTPRoute of the application. The caller owns the name and the namespace.

Context, a dict with:
  name       the name of the route, required
  namespace  the namespace of the route, usually .Release.Namespace
  route      the values map described in http-route.values.yaml: hostnames, service, port,
             pathPorts, pathPrefixes, blockedPaths, auth and gateway
*/ -}}
{{- define "ostendorf-http-route.httproute" -}}
{{- $r := .route }}
{{- if not $r.hostnames }}
{{- fail "hostnames is required: a route without one attaches to no listener" }}
{{- end }}
{{- if and $r.auth.enabled $r.pathPrefixes }}
{{- fail "auth routes every path; pathPrefixes cannot be combined with it" }}
{{- end }}
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: {{ required "name is required" .name }}
  namespace: {{ .namespace }}
spec:
  {{- /*
  One listener per hostname in the gateway chart, named after the hostname, so
  the route attaches to each of them. A public hostname's listener sits on the
  public Gateway and an internal one's on the private Gateway (ADR 39), so an
  application with both kinds of name has a parentRef on each.
  */}}
  parentRefs:
    {{- range $hostname := $r.hostnames }}
    {{- if not $hostname.name }}
    {{- fail "every hostname needs a name" }}
    {{- end }}
    - name: {{ if default false $hostname.public }}{{ required "gateway.publicName is required" $r.gateway.publicName }}{{ else }}{{ required "gateway.privateName is required" $r.gateway.privateName }}{{ end }}
      namespace: {{ required "gateway.namespace is required" $r.gateway.namespace }}
      sectionName: https-{{ $hostname.name | replace "." "-" }}
    {{- end }}
  hostnames:
    {{- range $hostname := $r.hostnames }}
    - {{ $hostname.name | quote }}
    {{- end }}
  rules:
    {{- if $r.auth.enabled }}
    {{- /*
    oauth2-proxy's own paths on the application's name, without the filter: the
    login's start and callback land here, so the session cookie is set for the
    name the user asked for. /ping, /ready and /robots.txt it answers 200 for
    anyone, which the filter would take as allowed; routed here, the
    application's own paths of these names are never reached unauthenticated.
    */}}
    - matches:
        - path:
            type: PathPrefix
            value: /oauth2
        - path:
            type: Exact
            value: /ping
        - path:
            type: Exact
            value: /ready
        - path:
            type: Exact
            value: /robots.txt
      backendRefs:
        - name: {{ $r.auth.service | quote }}
          namespace: {{ $r.auth.namespace | quote }}
          port: {{ $r.auth.port | int }}
    {{- end }}
    {{- /*
    Paths the route refuses to carry: an application's own /metrics, which the
    collector scrapes on the Service and which must not be reachable from
    outside. 302 to / on the host the client asked for, so the page answers
    instead. Cilium supports the redirect's path field, HTTPRoutePathRedirect in
    its conformance report; no hostname, so the request keeps its own, and no
    scheme, for the reason the redirect helper gives.
    */}}
    {{- range $path := $r.blockedPaths }}
    {{- if or (not (hasPrefix "/" $path)) (eq $path "/") }}
    {{- fail (printf "blocked path %s starts with a slash and is not / alone, which would block the whole route" $path) }}
    {{- end }}
    {{- if hasKey $r.pathPorts $path }}
    {{- fail (printf "%s is both blocked and in pathPorts; two rules would match it exactly" $path) }}
    {{- end }}
    {{- if and $r.auth.enabled (has $path (list "/ping" "/ready" "/robots.txt")) }}
    {{- fail (printf "%s is oauth2-proxy's on an auth route and cannot also be blocked" $path) }}
    {{- end }}
    - matches:
        - path:
            type: Exact
            value: {{ $path | quote }}
      filters:
        - type: RequestRedirect
          requestRedirect:
            path:
              type: ReplaceFullPath
              replaceFullPath: /
            statusCode: 302
    {{- end }}
    {{- /*
    Single paths that go to another port of the same Service, for example
    OpenSpeedTest's /upload (ADR 35). An exact match beats the catch all below
    regardless of the order they are listed in.
    */}}
    {{- range $path, $port := $r.pathPorts }}
    - matches:
        - path:
            type: Exact
            value: {{ $path | quote }}
      {{- if $r.auth.enabled }}
      {{- include "ostendorf-http-route.authFilter" $r.auth | nindent 6 }}
      {{- end }}
      backendRefs:
        - name: {{ required "service is required" $r.service }}
          port: {{ $port | int }}
    {{- end }}
    {{- /*
    Everything else, or only these prefixes when the route is limited to them
    (Keycloak's public name, ADR 51). A request outside them matches no rule
    and the Gateway answers 404 itself.
    */}}
    - {{- if $r.pathPrefixes }}
      matches:
        {{- range $prefix := $r.pathPrefixes }}
        {{- if not (hasPrefix "/" $prefix) }}
        {{- fail (printf "path prefix %s must start with a slash" $prefix) }}
        {{- end }}
        - path:
            type: PathPrefix
            value: {{ $prefix | quote }}
        {{- end }}
      {{- end }}
      {{- if $r.auth.enabled }}
      {{- include "ostendorf-http-route.authFilter" $r.auth | nindent 6 }}
      {{- end }}
      backendRefs:
        - name: {{ required "service is required" $r.service }}
          port: {{ required "port is required" $r.port | int }}
{{- end -}}

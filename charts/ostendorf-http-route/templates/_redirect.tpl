{{- /*
The route <name>-redirect for old names kept alive as redirects: their own route, because an
HTTPRoute's hostnames apply to every rule in it. Each name has its own listener in the
gateway chart, on the Gateway public-hostnames.yaml puts it on (ADR 39). 302 as
the docker host's redirect hosts did unless redirectStatusCode says 301, path
and query kept.

No scheme in the redirect: Cilium turns scheme https into a match on requests
whose X-Forwarded-Proto is not https, its guard for plain HTTP to HTTPS
redirects. On these HTTPS listeners every request is https, so nothing
matched and Envoy answered 404. Without a scheme the redirect keeps the
request's own, which is https here.

No hostnames either: each parentRef is a listener bound to exactly one name,
so the route takes the name from the listener.

Renders nothing while route.redirects is empty. The caller owns the name and the namespace.

Context, a dict with:
  name       the name of the main route, the redirect route is <name>-redirect
  namespace  the namespace of the route, usually .Release.Namespace
  route      the values map described in http-route.values.yaml: hostnames, redirects,
             redirectTarget, redirectStatusCode and gateway
*/ -}}
{{- define "ostendorf-http-route.redirect" -}}
{{- $r := .route }}
{{- if $r.redirects }}
{{- $target := required "redirectTarget is required when redirects are set" $r.redirectTarget }}
{{- $known := list }}
{{- range $r.hostnames }}
{{- $known = append $known .name }}
{{- end }}
{{- /*
The values schema rejects any other code at install. This guard covers a render that skips the
schema and a value of another type, such as the string "301".
*/ -}}
{{- $code := $r.redirectStatusCode }}
{{- if not (and (or (kindIs "float64" $code) (kindIs "int" $code) (kindIs "int64" $code)) (or (eq (float64 $code) 301.0) (eq (float64 $code) 302.0))) }}
{{- fail (printf "redirectStatusCode must be the number 301 or 302, got %v" $code) }}
{{- end }}
{{- if not (has $target $known) }}
{{- fail (printf "redirectTarget %s is not one of the route's hostnames" $target) }}
{{- end }}
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: {{ required "name is required" .name }}-redirect
  namespace: {{ .namespace }}
spec:
  parentRefs:
    {{- range $redirect := $r.redirects }}
    {{- if not $redirect.name }}
    {{- fail "every redirect needs a name" }}
    {{- end }}
    {{- if has $redirect.name $known }}
    {{- fail (printf "%s is a hostname of the route and cannot also redirect" $redirect.name) }}
    {{- end }}
    - name: {{ if default false $redirect.public }}{{ required "gateway.publicName is required" $r.gateway.publicName }}{{ else }}{{ required "gateway.privateName is required" $r.gateway.privateName }}{{ end }}
      namespace: {{ required "gateway.namespace is required" $r.gateway.namespace }}
      sectionName: https-{{ $redirect.name | replace "." "-" }}
    {{- end }}
  rules:
    - filters:
        - type: RequestRedirect
          requestRedirect:
            hostname: {{ $target | quote }}
            statusCode: {{ int $code }}
{{- end }}
{{- end -}}

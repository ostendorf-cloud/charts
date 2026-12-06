{{/*
One rule of a NetworkPolicy, shared by the egress and ingress helpers below. Called with a dict:
"helper" (the public helper's name, for the error), "peerKey" ("to" or "from"), "peers" (a raw
NetworkPolicy peer list), "port" and "protocol" (default TCP).

An empty peer list leaves the peer key out. A rule without a peer key matches every peer, so the
rule opens the port only. A numeric port renders as a number, anything else as a string, which is
how a named container port stays valid.
*/}}
{{- define "ostendorf-netpol.rule" -}}
{{- $port := toString (.port | default "") -}}
{{- if not $port -}}
{{- fail (printf "%s needs a port: a rule without one would open every port." .helper) -}}
{{- end -}}
{{- if .peers -}}
{{ .peerKey }}:
  {{- toYaml .peers | nindent 2 }}
{{ end -}}
ports:
  - protocol: {{ .protocol | default "TCP" }}
    {{- if regexMatch "^[0-9]+$" $port }}
    port: {{ atoi $port }}
    {{- else }}
    port: {{ $port | quote }}
    {{- end }}
{{- end -}}

{{/*
One egress rule, as a YAML mapping. Called with a dict: "to" (a raw peer list, may be empty), "port"
and optionally "protocol". An empty "to" opens the port to any destination. Turn the output into
a rule with "fromYaml".
*/}}
{{- define "ostendorf-netpol.egressRule" -}}
{{- include "ostendorf-netpol.rule" (dict "helper" "ostendorf-netpol.egressRule" "peerKey" "to" "peers" .to "port" .port "protocol" .protocol) -}}
{{- end -}}

{{/*
One ingress rule, as a YAML mapping. Called with a dict: "from" (a raw peer list, may be empty),
"port" and optionally "protocol". An empty "from" admits the port from any source.
*/}}
{{- define "ostendorf-netpol.ingressRule" -}}
{{- include "ostendorf-netpol.rule" (dict "helper" "ostendorf-netpol.ingressRule" "peerKey" "from" "peers" .from "port" .port "protocol" .protocol) -}}
{{- end -}}

{{/*
The ingress rule that admits the metrics scraper, as a YAML mapping. Called with a dict: "from" (a
raw peer list, the value of networkPolicy.scraper.from) and optionally "port", the metrics port,
default 9090. It renders one TCP rule on that port. Turn the output into a rule with "fromYaml".

It fails on an empty "from", unlike ingressRule: a chart that wants no scraper rule skips the call,
and a rule with no peer would admit the metrics port from every source. The default peers, the
namespace monitoring, live in networkpolicy.values.yaml, not here.
*/}}
{{- define "ostendorf-netpol.scraperRule" -}}
{{- if not .from -}}
{{- fail "networkPolicy.scraper.from must name the scraper: a rule with no peer would admit the metrics port from every source." -}}
{{- end -}}
{{- include "ostendorf-netpol.ingressRule" (dict "from" .from "port" (.port | default 9090)) -}}
{{- end -}}

{{/*
The DNS egress rule, as a YAML mapping: UDP and TCP 53 to the peers in "to". Called with a dict
holding "to", the value of networkPolicy.dns.to. It fails on an empty list, because an egress
policy with no DNS rule stops every lookup. The policy skeleton calls it, so a chart rarely does.
*/}}
{{- define "ostendorf-netpol.dnsRule" -}}
{{- if not .to -}}
{{- fail "networkPolicy.dns.to must name where DNS runs: an egress policy with no DNS rule stops every lookup." -}}
{{- end -}}
to:
  {{- toYaml .to | nindent 2 }}
ports:
  - protocol: UDP
    port: 53
  - protocol: TCP
    port: 53
{{- end -}}

{{/*
Fails the render when a rule with no destination would reopen a port that another switch blocks.
Called with a dict:
  "rules"   a list of dicts with "key" (the target's name), "to" (its peer list) and "port"
  "port"    the guarded port
  "allowed" the value of the switch that lets that port open, false while the port is blocked
  "switch"  the full name of that switch, for the message
"allowed" must be a boolean: a string such as "false" is truthy, so it fails the render.
The helper renders nothing. A rule on another port, a rule with a destination and an allowed port
all pass. It checks only the rules passed to it, and compares port numbers as text, so a port only
rule in extraEgress or a named port such as https gets past it. Call it inside the policy block of
the chart.
*/}}
{{- define "ostendorf-netpol.guardPortOnly" -}}
{{- if not (kindIs "bool" .allowed) -}}
{{- fail (printf "ostendorf-netpol.guardPortOnly needs a boolean for allowed, got %s: a string such as \"false\" is truthy and would switch the guard off." (kindOf .allowed)) -}}
{{- end -}}
{{- if not .allowed -}}
{{- $guard := . -}}
{{- range .rules -}}
{{- if and (not .to) (eq (toString .port) (toString $guard.port)) -}}
{{- fail (printf "networkPolicy.%s.to must name the destination: its rule opens port %s, and with no destination it lets the pod reach every host on that port, which cancels %s=false. Set networkPolicy.%s.to, or set %s=true." .key (toString $guard.port) $guard.switch .key $guard.switch) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
The NetworkPolicy of a chart. Called with a dict:
  "context"        the root context of the chart, for networkPolicy values
  "name"           the policy name
  "labels"         a dict of the chart's labels
  "selectorLabels" a dict of the labels that select the pods, never empty
  "egress"         a list of the chart's own egress rules, default empty
  "ingress"        a list of the chart's own ingress rules, optional, see below
Renders nothing while networkPolicy.enabled is false. A missing "enabled" key counts as true.

The DNS rule comes first, then "egress", then networkPolicy.extraEgress as it is. Egress is always
a policy type. Ingress is a policy type only when the chart passes an "ingress" list, empty or
not, or when networkPolicy.extraIngress holds rules. An empty "ingress" list denies all ingress.
The rules of "ingress" come first, then networkPolicy.extraIngress as it is.
*/}}
{{- define "ostendorf-netpol.policy" -}}
{{- $np := .context.Values.networkPolicy | default dict -}}
{{- if or (not (hasKey $np "enabled")) $np.enabled -}}
{{- if not .name -}}
{{- fail "ostendorf-netpol.policy needs a name." -}}
{{- end -}}
{{- if not .selectorLabels -}}
{{- fail "ostendorf-netpol.policy needs selectorLabels: an empty selector would select every pod of the namespace." -}}
{{- end -}}
{{- $dns := include "ostendorf-netpol.dnsRule" (dict "to" ($np.dns | default dict).to) | fromYaml -}}
{{- $egress := prepend (concat (.egress | default list) ($np.extraEgress | default list)) $dns -}}
{{- $ingress := concat (.ingress | default list) ($np.extraIngress | default list) -}}
{{- $withIngress := or (hasKey . "ingress") (not (empty $np.extraIngress)) -}}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: {{ .name }}
  labels:
    {{- toYaml .labels | nindent 4 }}
spec:
  podSelector:
    matchLabels:
      {{- toYaml .selectorLabels | nindent 6 }}
  policyTypes:
    - Egress
    {{- if $withIngress }}
    - Ingress
    {{- end }}
  egress:
    {{- toYaml $egress | nindent 4 }}
  {{- with $ingress }}
  ingress:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end -}}
{{- end -}}

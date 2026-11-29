#!/usr/bin/env bash
# Copyright 2026 Simon Ostendorf
# SPDX-License-Identifier: Apache-2.0
#
# Usage: test-chart-install.sh
#
# Installs every test chart under test-charts/ into a throwaway kind cluster, once with its default
# values and once per values file in its ci/ directory. Each install is a release of its own in a
# namespace of its own, waited for with "helm install --wait". The script then checks that the
# release is deployed, that the NetworkPolicy exists, that its selector matches the running pod
# and that the policy limits egress with DNS first. A cluster without a CNI that
# enforces policy still accepts the object, so the script does not probe traffic. The cluster and
# the kubeconfig are removed on every exit, a failure included. Run by the chart-install job in
# .github/workflows/checks.yaml.
set -euo pipefail

cluster="charts-install-$$"
install_timeout="180s"
count=0

workdir="$(mktemp -d "${TMPDIR:-/tmp}/charts-install.XXXXXX")"
# A kubeconfig of its own keeps the run away from the caller's contexts.
export KUBECONFIG="${workdir}/kubeconfig"

cleanup() {
  local status=$?
  if [[ $status -ne 0 && -s $KUBECONFIG ]]; then
    echo "---- cluster state ----" >&2
    kubectl get all,networkpolicy --all-namespaces >&2 || true
    kubectl describe pods --all-namespaces >&2 || true
    echo "---- end cluster state ----" >&2
  fi
  kind delete cluster --name "$cluster" >/dev/null 2>&1 || true
  rm -rf "$workdir"
  exit "$status"
}
trap cleanup EXIT

kind create cluster --name "$cluster" --wait 120s

# install_release <chart> <values file or empty>
install_release() {
  local chart="$1" values="$2"
  local name release namespace policy got_types dns_port selected
  name="$(basename "$chart")"
  count=$((count + 1))
  release="${name}-${count}"
  namespace="$release"

  local args=()
  if [[ -n $values ]]; then
    args+=(--values "$values")
  fi
  echo "installing ${chart} as ${release} with values: ${values:-defaults}"
  helm install "$release" "$chart" \
    --namespace "$namespace" \
    --create-namespace \
    ${args[@]+"${args[@]}"} \
    --wait \
    --timeout "$install_timeout"

  local deployed
  deployed="$(helm list --namespace "$namespace" --deployed --filter "^${release}\$" --short)"
  if [[ $deployed != "$release" ]]; then
    echo "release ${release} is not in status deployed" >&2
    helm list --namespace "$namespace" --all >&2 || true
    return 1
  fi

  # The pod the policy selects has to exist and run, or the policy applies to nothing.
  policy="${release}-${name}"
  local selector
  selector="$(kubectl --namespace "$namespace" get networkpolicy "$policy" \
    --output "go-template={{range \$k, \$v := .spec.podSelector.matchLabels}}{{\$k}}={{\$v}},{{end}}")"
  selector="${selector%,}"
  if [[ -z $selector ]]; then
    echo "networkpolicy ${policy} has an empty pod selector" >&2
    return 1
  fi
  selected="$(kubectl --namespace "$namespace" get pods --selector "$selector" \
    --field-selector status.phase=Running --output name | wc -l | tr -d ' ')"
  if [[ $selected != "1" ]]; then
    echo "networkpolicy ${policy} selects ${selected} running pods with ${selector}, want 1" >&2
    return 1
  fi

  # The contract: egress is always limited, and the first egress rule is DNS on port 53.
  got_types="$(kubectl --namespace "$namespace" get networkpolicy "$policy" \
    --output 'go-template={{range .spec.policyTypes}}{{.}} {{end}}')"
  if [[ " ${got_types}" != *" Egress "* ]]; then
    echo "networkpolicy ${policy} has policy types \"${got_types}\", want Egress among them" >&2
    return 1
  fi
  dns_port="$(kubectl --namespace "$namespace" get networkpolicy "$policy" \
    --output 'go-template={{(index (index .spec.egress 0).ports 0).port}}')"
  if [[ $dns_port != "53" ]]; then
    echo "networkpolicy ${policy} opens port \"${dns_port}\" first, want the DNS port 53" >&2
    return 1
  fi
}

for chart in test-charts/*/; do
  chart="${chart%/}"
  [[ -f "${chart}/Chart.yaml" ]] || continue
  helm dependency build "$chart"
  install_release "$chart" ""
  for values in "${chart}"/ci/*.yaml; do
    [[ -f $values ]] || continue
    install_release "$chart" "$values"
  done
done

if [[ $count -eq 0 ]]; then
  echo "no test chart found under test-charts/" >&2
  exit 1
fi

echo "chart install test passed for ${count} release(s)"

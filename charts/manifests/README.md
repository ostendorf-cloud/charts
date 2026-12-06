# manifests

Application chart that renders complete Kubernetes objects it is handed as YAML strings.

## What it does

- Emits every entry of `manifests` as it is.
- Helm then owns the objects, removes them when they leave the list and orders them by kind.
- Takes strings on purpose. Helm reads numbers in values as float64, and a large integer such as
  `1000000000` would print as `1e+09`. A string passes through untouched.

## Install

The package is published on release as an OCI chart.

```sh
helm install manifests oci://ghcr.io/ostendorf-cloud/charts/manifests \
  --namespace default \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `manifests` | `[]` | List of complete Kubernetes objects, each one a YAML string. |

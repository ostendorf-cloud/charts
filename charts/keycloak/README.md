# keycloak

Application chart that renders Keycloak for the Keycloak Operator.

## What it does

- Renders a `Keycloak` object named `keycloak`. The operator makes the StatefulSet `keycloak` and the Service
  `keycloak-service` on port 8080 of it.
- Renders an `ExternalSecret` for the bootstrap service account, read from OpenBao.
- TLS ends at the Gateway, Keycloak speaks plain HTTP behind it.
- Fails the render when `hostname` or `admin` is no full `https://` URL, or when both are the same.
- Needs the Keycloak Operator, External Secrets and a CloudNativePG database in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install keycloak oci://ghcr.io/ostendorf-cloud/charts/keycloak \
  --namespace keycloak \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `instances` | `2` | Pods, one per node. |
| `hostname` | none, required | Full URL of the frontend and the issuer. |
| `admin` | none, required | Full URL of the admin console. |
| `database.host`, `database.name`, `database.secret` | none, required | Service, database and basic-auth Secret of the cluster. |
| `database.port` | `5432` | Port of the database. |
| `bootstrap.store`, `bootstrap.key` | none, required | ClusterSecretStore and path of the bootstrap account. |
| `bootstrap.secretName` | `keycloak-bootstrap-service` | Secret the operator names in `bootstrapAdmin.service`. |
| `resources.cpu`, `resources.memoryRequest`, `resources.memoryLimit` | `100m`, `1280Mi`, `2Gi` | Per pod. No CPU limit. |
| `monitoringNamespace` | `monitoring` | Namespace of the metrics collector. |
| `chartChecksum` | `""` | Changes when the chart's own files change. |

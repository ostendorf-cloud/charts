# object-storage

Application chart that renders the configuration Secret and the S3 Service of a SeaweedFS release.

## What it does

- Renders the Secret the SeaweedFS release mounts as `filer.s3.existingConfigSecret`, with the admin identity.
- Renders the Service `s3` that selects the filer pods of the SeaweedFS release.
- Takes the admin keys as sensitive values from the caller. Never put real keys into a file of this repository.

## Install

The package is published on release as an OCI chart.

```sh
helm install object-storage oci://ghcr.io/ostendorf-cloud/charts/object-storage \
  --namespace seaweedfs \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `configSecret` | `seaweedfs-s3-config` | Name of the Secret. SeaweedFS reads the key `seaweedfs_s3_config`. |
| `admin.name` | `tofu-admin` | Name of the static admin identity. |
| `admin.accessKey`, `admin.secretKey` | none, required | Keys of the admin identity. |
| `service.name` | `s3` | Name of the Service. |
| `service.port` | `8333` | Port of the Service. |
| `service.seaweedfsRelease` | `seaweedfs` | Release name the Service selects. |

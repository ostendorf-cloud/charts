# cdi

Application chart that renders the `CDI` resource the cdi-operator watches for.
The operator then deploys the Containerized Data Importer, which imports disk images into PVCs for KubeVirt VMs.

## What it does

- Renders one cluster scoped `CDI` object named `cdi`.
- The operator deploys CDI into the namespace of the release.
- Needs the cdi-operator and its CRDs in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install cdi oci://ghcr.io/ostendorf-cloud/charts/cdi \
  --namespace kubevirt
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `dataVolumeTTLSeconds` | `-1` | Seconds CDI keeps a DataVolume after its import. `-1` never deletes. |
| `uninstallStrategy` | `BlockUninstallIfWorkloadsExist` | Refuses an uninstall while DataVolumes or PVCs exist. |
| `featureGates` | `[HonorWaitForFirstConsumer]` | CDI feature gates. |

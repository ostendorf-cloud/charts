# kubevirt

Application chart that renders the `KubeVirt` resource virt-operator watches for.

## What it does

- Renders one `KubeVirt` object with feature gates, a workload update method and host devices.
- Offers USB and PCI devices to VMs under a resource prefix per bus.
- Wires the ServiceMonitor of virt-operator to the metrics collector when the monitor values are set.
- Needs the KubeVirt operator in the cluster.

## Install

The package is published on release as an OCI chart.

```sh
helm install kubevirt oci://ghcr.io/ostendorf-cloud/charts/kubevirt \
  --namespace kubevirt \
  --values values.yaml
```

## Values

| Value | Default | Meaning |
| --- | --- | --- |
| `featureGates` | `LiveMigration`, `NetworkBindingPlugins`, `HostDevices` | KubeVirt feature gates. |
| `workloadUpdateMethods` | `[LiveMigrate]` | How workloads move during an operator update. |
| `usbResourcePrefix`, `pciResourcePrefix` | `usb-device.ostendorf.systems`, `pcie-device.ostendorf.systems` | Resource prefixes per bus. |
| `monitorNamespace`, `monitorAccount` | `""` | Namespace and ServiceAccount of the metrics collector. |
| `serviceMonitorNamespace` | `""` | Namespace of the ServiceMonitor. |
| `usbHostDevices` | `{}` | Name to `vendor` and `product`. |
| `pciHostDevices` | `{}` | Name to `vendor` and `device`. Only devices bound to vfio-pci are advertised. |

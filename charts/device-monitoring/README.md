# device-monitoring

Monitoring for devices outside the cluster. SNMPv3 credentials, one Probe per device and extra
modules for snmp_exporter passed in through values, plus MKTXP for the router's API.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- An snmp_exporter release that reads the auths Secret and the modules ConfigMap as extra config files.
- External Secrets, with one `ClusterSecretStore` per device mount.
- The Prometheus Operator CRDs `Probe` and `ServiceMonitor`, and a metrics collector that picks them up.

## Values

| Value | Description |
| --- | --- |
| `snmp.prober` | The snmp_exporter Service the Probes send the collector to |
| `snmp.interval` | Probe interval, default `60s` |
| `snmp.scrapeTimeout` | Probe scrape timeout, default `30s` |
| `snmp.authsSecret` | Name of the Secret holding `auths.yml`, default `snmp-exporter-auths` |
| `snmp.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `snmp.modulesConfigMap` | Name of the ConfigMap with the extra modules, default `snmp-exporter-modules`. Required when `snmp.modules` is set |
| `snmp.modules` | Map of file name to file content as a string, default `{}`. The ConfigMap renders only when it is not empty |
| `snmp.devices` | Map keyed by the device short name. It must not be empty |
| `snmp.devices.<name>.hostname` | Becomes the `instance` label |
| `snmp.devices.<name>.address` | IPv4 address that is polled |
| `snmp.devices.<name>.modules` | snmp_exporter modules, a non empty list |
| `snmp.devices.<name>.store` | `ClusterSecretStore` of the device mount |
| `snmp.devices.<name>.key` | Path in the store, with `username`, `auth_password` and `priv_password` |
| `mktxp.enabled` | Render MKTXP, default `false` |
| `mktxp.image` | MKTXP image |
| `mktxp.refreshInterval` | ExternalSecret refresh interval, default `1h` |
| `mktxp.router.name` | Section name of the router in the MKTXP config |
| `mktxp.router.address` | Router address, the API port is 8728 |
| `mktxp.router.store` | `ClusterSecretStore` that holds the router login |
| `mktxp.router.key` | Path of the login, with `username` and `password` |
| `chartChecksum` | Free value that changes the release, for example when `snmp.modules` changes |

A missing required value fails the render and names the value.

## Behaviour

- Every device becomes one Probe with job `snmp`, the hostname as `instance` and the short name as `device`.
- The auths ExternalSecret writes one SNMPv3 `authPriv` entry per device.
- The modules ConfigMap has one key per entry of `snmp.modules`. The chart ships no module files.
  Without entries, no ConfigMap renders.
- MKTXP restarts to pick up a changed router password.

## Uninstall

Removing the release removes the Probes, ExternalSecrets, Secrets, ConfigMap and the MKTXP workload.

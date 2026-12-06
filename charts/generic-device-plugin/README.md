# generic-device-plugin

squat/generic-device-plugin as a DaemonSet. It advertises plain Linux device nodes, such as the iGPU
render device, as countable Kubernetes resources. A pod gets the device without a hostPath or
privileges of its own.

The chart is installable and has required values. Lint, render and tests run with `ci/default.yaml`.

## Prerequisites

- A namespace that allows the privileged pod security level. The plugin runs privileged and mounts the
  node's `/dev` and the kubelet device plugin directory.

## Values

| Value | Description |
| --- | --- |
| `image` | Image reference with tag and digest. Required |
| `domain` | Resource domain devices are advertised under, `<domain>/<name>`. Required |
| `devices` | List of devices. Each entry becomes one `--device` flag. Required, never empty |
| `devices[].name` | Resource name |
| `devices[].groups[].count` | How many pods may hold the device at once |
| `devices[].groups[].paths[].path` | Device node path on the node |
| `nodeSelector` | Nodes this instance runs on, default every node |
| `hostDev` | The node's `/dev`, default `/dev` |
| `pluginDirectory` | Where kubelet looks for plugin sockets, default `/var/lib/kubelet/device-plugins` |
| `resources` | Requests and limits of the plugin container |

A missing required value fails the render and names the value.

## Behaviour

- A node without the path advertises zero of the resource.
- The pod tolerates every taint and uses the `system-node-critical` priority class.
- There are no probes. A failing probe would restart a working plugin and make kubelet drop the resource.

## Uninstall

Removing the release removes the DaemonSet. Pods that hold a device keep it until they restart.

# install-crds

Installs pinned upstream CRD bundles with a Job that applies them server side and then waits for
every CRD to be Established.

One release per component, in that component's namespace. CRDs are cluster scoped, so the namespace
only decides where the release metadata lives.

## Why a Job

- A Helm release is stored in one Secret capped at 1MiB. The upstream bundles come close on their
  own, and client side apply additionally stores the object in a 256KiB annotation.
- Rendering CRDs as templates makes Helm their owner, so an uninstall or a release rename deletes
  them, and deleting a CRD deletes every custom resource of that kind in the cluster. The only guard
  was an annotation on each one.
- Nothing prunes a CRD that disappears from a bundle. That is the wanted behaviour: a CRD is removed
  by hand, after its custom resources are gone.

## Values

| Value | Description |
| --- | --- |
| `bundles[].name` | Names the init container and the ConfigMap key |
| `bundles[].url` | The pinned upstream file. The Job downloads it |
| `bundles[].sha256` | Checksum of that file, computed in the plan. The Job refuses anything else |
| `bundles[].gzip` | The bundle gzipped and base64 encoded, used instead of `url` |
| `bundles[].crds` | Every CRD the bundle defines, by full name. The Job waits for each one |
| `image` | kubectl, a shell, wget and sha256sum |
| `hostNetwork` | For CRDs that go in before the CNI runs |
| `apiServer` | `host:port` of the API server, needed with `hostNetwork` |
| `tolerations` | What the Job needs to land on a node that is not Ready yet |
| `establishedTimeout` | Seconds to wait for the CRDs, default 120 |

A bundle carries exactly one of `url` and `gzip`. `url` keeps the bundle out of the release and the
checksum ties what the cluster applies to what the plan asserted on. `gzip` carries it along for the
case where a pod has no way out of the cluster yet, and gzipped it is a fraction of the raw YAML.

## Upgrades

The Job's name carries a hash of the bundles, the image and the settings, because a Job's spec is
immutable. A change is a new Job and Helm removes the old one in the same upgrade; an unchanged
release re-runs nothing. Completed Jobs are cleaned up an hour after they finish.

`kubectl apply --server-side --force-conflicts` takes ownership from whoever applied the CRD before,
which is how a CRD previously installed by a Helm release moves over without being touched by hand.

## Uninstall

Removing the release removes the Job, the ConfigMap and the RBAC. Every CRD stays, along with every
custom resource.

# media-app

One application of the media automation stack. The chart renders a Deployment, its Service, a
configuration volume and an optional VPN sidecar. The release name is the application's name.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- A storage class for the configuration volume.
- A claim of another release for the media library, only with `media.claim`.
- A Secret built from OpenBao by another release, only with `secretName` or `vpn.enabled`.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `port` | Port of the application and of the Service. Required |
| `config.storageClass` | Storage class of the configuration volume, default `longhorn` |
| `config.size` | Size of the configuration volume, default `1Gi` |
| `config.mountPath` | Mount path of the configuration volume, default `/config` |
| `media.claim` | Claim of the media library, empty leaves the mount out |
| `media.mountPath` | Mount path of the media library, default `/media` |
| `uid` | User of the files on the dataset, default `568` |
| `gid` | Group of the files on the dataset and `fsGroup` of the pod, default `568` |
| `usermap` | The image maps `PUID` and `PGID` itself, default `true` |
| `imageUser` | The image runs as the user it was built with, default `false` |
| `timezone` | Time zone, default `Europe/Berlin` |
| `clusterDomain` | Cluster DNS domain for the VPN pod's search list, default `cluster.local` |
| `probePath` | Path of the HTTP probes, empty falls back to a TCP connect |
| `env` | Plain environment as a map, nothing secret, default none |
| `secretName` | Secret loaded with `envFrom`, empty leaves it out |
| `secretChecksum` | Checksum of the Secret's composition. Required with `secretName` |
| `vpn.enabled` | Add the Gluetun sidecar, default `false` |
| `vpn.image` | Gluetun image. Required with `vpn.enabled` |
| `vpn.dnsServer` | IPv4 cluster DNS address. Required with `vpn.enabled` |
| `vpn.secretName` | Secret with `WIREGUARD_PRIVATE_KEY`. Required with `vpn.enabled` |
| `vpn.secretChecksum` | Checksum of that Secret. Required with `vpn.enabled` |
| `vpn.provider` | VPN provider, default `nordvpn` |
| `vpn.type` | VPN type, default `wireguard` |
| `vpn.countries` | Server countries, default none |
| `vpn.mtu` | WireGuard MTU, default `1420` |
| `vpn.outboundSubnets` | Subnets reachable without the tunnel. Required with `vpn.enabled` |
| `vpn.resources` | Requests and limits of the sidecar, default none |
| `resources` | Requests and limits of the application, default none |

A missing required value fails the render and names the value.

## Behaviour

- One replica with the `Recreate` strategy, because SQLite sits on a `ReadWriteOnce` volume.
- The pod runs as `uid` and `gid` unless `usermap` or `imageUser` is set.
- The VPN sidecar owns the default route of the pod. The application loses the internet when the tunnel is down.
- With the VPN the pod uses the IPv4 cluster DNS alone.

## Uninstall

The configuration volume claim stays, with `helm.sh/resource-policy: keep`. Everything else is removed.

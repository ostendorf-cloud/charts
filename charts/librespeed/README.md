# librespeed

LibreSpeed, a browser based network speed test on Apache and PHP. It measures throughput, ping and
jitter inside the home network. One pod runs behind a LoadBalancer Service on fixed addresses.

The chart is installable and has required values. Lint, render and tests run with `ci/*.yaml`.

## Prerequisites

- Cilium LB IPAM, which honours the `lbipam.cilium.io/ips` annotation.

## Values

| Value | Description |
| --- | --- |
| `image` | Image with tag and digest. Required |
| `loadBalancerIP` | Fixed IPv4 address of the Service. Required |
| `loadBalancerIPv6` | Fixed IPv6 address. Setting it makes the Service dual stack |
| `containerPort` | Port Apache listens on inside the container, default `8080` |
| `resources` | Requests and limits of the container, default none |

A missing required value fails the render and names the value.

## Behaviour

- One replica, because the test measures the path to a single pod.
- The Service serves plain HTTP on port 80.
- The Service uses `externalTrafficPolicy: Cluster`, so every node can take the traffic.
- Telemetry is off, so the pod holds no state and needs no database.

## Uninstall

Everything the chart renders is removed.

# network module

Custom VPC for a private GKE cluster.

Creates: VPC (custom mode), one subnet with Pod and Service secondary ranges,
VPC flow logs, Private Google Access, Cloud Router + Cloud NAT, and ingress firewall rules.

Security choices:
- Nodes get no public IPs; outbound traffic goes through Cloud NAT.
- SSH is only allowed from Google IAP (`35.235.240.0/20`), never from the internet.
- A precondition blocks any firewall rule with `0.0.0.0/0`.
- Firewall logging and flow logs are on.

Note: these GCP resources do not support labels.

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `project_id` | GCP project ID | required |
| `region` | Region for subnet, router, NAT | required |
| `name` | Base name for resources | required |
| `subnet_cidr` | Node subnet CIDR | required |
| `pods_cidr` | Pods secondary range | required |
| `services_cidr` | Services secondary range | required |
| `master_ipv4_cidr` | GKE control plane `/28` | required |
| `enable_iap_ssh` | Allow SSH via IAP only | `true` |
| `flow_log_sampling` | Flow log sample rate (0-1] | `0.5` |

## Outputs
`network_id`, `network_name`, `subnet_id`, `subnet_name`, `pods_range_name`, `services_range_name`

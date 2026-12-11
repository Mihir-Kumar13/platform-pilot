# gke module

A small, hardened, private GKE Standard cluster with one autoscaling node pool.

## Security defaults
| Setting | Value | Why |
|---------|-------|-----|
| Private nodes | on | Nodes have no public IPs |
| Control plane access | authorized networks only | Only your IP can reach the API; `0.0.0.0/0` is rejected |
| Workload Identity | on (`GKE_METADATA`) | Pods get Google identities without key files |
| Shielded nodes | on + secure boot + integrity monitoring | Protects node boot chain |
| Release channel | `REGULAR` | Google patches and upgrades automatically |
| Maintenance window | weekends, 02:00-10:00 UTC | Upgrades happen at a known time |
| Network policy | Calico, enabled | Enforces `NetworkPolicy` per namespace |
| Legacy metadata endpoints | off | Blocks old, unsafe metadata API |
| Legacy ABAC / client certs | off | Use RBAC and IAM only |
| Node SA | dedicated, least-privilege | Validation rejects the default compute SA |
| Node image | `COS_CONTAINERD` | Minimal, hardened OS |
| Upgrades | surge 1, unavailable 0 | No capacity drop during upgrades |

## Cost defaults
Zonal cluster (free tier covers the fee for one), one `e2-medium` **Spot** node,
autoscaling 1-2, 30 GB `pd-standard` disk.

## Checkov skips (with reasons)
- `CKV_GCP_65` Google Groups RBAC: needs a Google Workspace domain.
- `CKV_GCP_66` Binary Authorization: needs an attestation setup (Next steps).
- `CKV_GCP_24` PodSecurityPolicy: removed in Kubernetes 1.25.
- `CKV_GCP_69` on the cluster: there is no default pool; `GKE_METADATA` is set on
  the only node pool, which passes the check.

Note: the cluster is created with no default node pool (`initial_node_count = 0`),
which needs GKE `1.36.4-gke.1469000` or newer.

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `project_id` | GCP project ID | required |
| `name` | Cluster name | required |
| `zone` | Zone, e.g. `us-central1-a` | required |
| `network`, `subnetwork` | From the network module | required |
| `pods_range_name`, `services_range_name` | Secondary range names | required |
| `master_ipv4_cidr` | Control plane `/28` | required |
| `master_authorized_networks` | Map of label => CIDR allowed to reach the API | required |
| `node_service_account` | Node SA email | required |
| `labels` | Must include `env`, `owner` | required |
| `release_channel` | `RAPID`/`REGULAR`/`STABLE` | `REGULAR` |
| `maintenance_window` | `{start_time, end_time, recurrence}` | weekends |
| `machine_type` | Node machine type | `e2-medium` |
| `spot` | Use Spot VMs | `true` |
| `min_nodes` / `max_nodes` | Autoscaler limits | `1` / `2` |
| `disk_size_gb` / `disk_type` | Boot disk | `30` / `pd-standard` |
| `deletion_protection` | Block destroy | `true` |

## Outputs
`cluster_name`, `location`, `endpoint` (sensitive), `workload_identity_pool`, `node_pool_name`

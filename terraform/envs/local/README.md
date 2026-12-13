# envs/local

A free Kubernetes cluster on your laptop with **kind** (Kubernetes in Docker), made by Terraform.
Same Kubernetes version as the GKE REGULAR channel (`v1.36.4`).

Creates: 1 control-plane node + 1 worker node (Docker containers).
Kubeconfig is written to `terraform/envs/local/kubeconfig` (gitignored), not `~/.kube/config`.
State is local: this cluster lives only on this machine.

Phase 5 adds the `platform` namespace, team namespaces and the Helm release here.

## Use
```bash
make plan ENV=local
make apply ENV=local      # type yes; ~1-2 min
export KUBECONFIG=$PWD/terraform/envs/local/kubeconfig
kubectl get nodes
make destroy ENV=local    # removes the Docker containers
```

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `cluster_name` | kind cluster name | `platform-pilot` |
| `node_image` | kindest/node image | `kindest/node:v1.36.4` |
| `worker_count` | Worker nodes (0-3) | `1` |

## Outputs
`cluster_name`, `kubeconfig_path`, `kubectl_hint`, `endpoint`

Note: kind resources do not support GCP-style labels; nothing here is billed.

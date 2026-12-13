# Local env: kind cluster on Docker. Free; used for daily dev and CI.
# Local state is fine here: the cluster lives only on this machine.
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13.0"
    }
  }
}

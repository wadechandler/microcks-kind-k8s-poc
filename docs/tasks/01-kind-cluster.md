# Task 01: KIND Cluster Config + Setup

## Context

This task creates the KIND cluster configuration and the setup script that bootstraps a local
Kubernetes cluster with an NGINX Ingress Controller. After this task, running the setup script
will produce a ready-to-use cluster that can host Microcks.

The KIND cluster uses extra port mappings so that ports 80 and 443 on localhost route into the
cluster. Combined with nip.io hostnames, this means services are accessible at
`*.127.0.0.1.nip.io` without any `/etc/hosts` editing.

## Prerequisites
- Task 00 complete (directory structure exists)

## Key Files
- `.cursor/rules/00-project-standards.mdc` — Script standards, cluster name
- `.cursor/rules/10-infra.mdc` — KIND cluster patterns, NGINX ingress, hostname conventions

## Deliverables

### 1. `kind/cluster.yaml`

KIND cluster configuration:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    kubeadmConfigPatches:
      - |
        kind: InitConfiguration
        nodeRegistration:
          kubeletExtraArgs:
            node-labels: "ingress-ready=true"
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
        protocol: TCP
      - containerPort: 443
        hostPort: 443
        protocol: TCP
```

### 2. `scripts/setup-cluster.sh`

Bash script that:

1. Checks if the cluster already exists (`kind get clusters | grep -q microcks-poc`).
   - If it exists, print a message and skip creation.
   - If not, create it from `kind/cluster.yaml`.
2. Installs the NGINX Ingress Controller using the KIND-specific manifest:
   ```
   kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
   ```
3. Waits for the ingress controller pod to be ready:
   ```
   kubectl wait --namespace ingress-nginx \
     --for=condition=ready pod \
     --selector=app.kubernetes.io/component=controller \
     --timeout=120s
   ```
4. Prints a summary: cluster name, kubectl context, ingress status.

Script standards:
- `#!/usr/bin/env bash` + `set -euo pipefail`
- Variables at top: `CLUSTER_NAME="microcks-poc"`, `SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`, `PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"`
- Section headers with `echo "--- Section Name ---"`
- Reference `kind/cluster.yaml` relative to `PROJECT_ROOT`

## Acceptance Criteria

- [ ] `kind/cluster.yaml` exists and is valid YAML
- [ ] `scripts/setup-cluster.sh` is executable (`chmod +x`)
- [ ] Running `scripts/setup-cluster.sh` creates a KIND cluster named `microcks-poc`
- [ ] `kubectl get nodes` shows one control-plane node in Ready state
- [ ] NGINX Ingress Controller pod is running in `ingress-nginx` namespace
- [ ] Running the script again is idempotent (skips cluster creation if it exists)

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/01-kind-cluster.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- .cursor/rules/10-infra.mdc

Task: Create the KIND cluster config and setup script per the Deliverables section.

Steps:
1. Create kind/cluster.yaml with the port mappings and node labels.
2. Create scripts/setup-cluster.sh with idempotent cluster creation and NGINX ingress install.
3. Make the script executable: chmod +x scripts/setup-cluster.sh
4. Verify: run the script and confirm the cluster + ingress are up.

Do NOT install Microcks or create any Helm values — that's Task 02.
```

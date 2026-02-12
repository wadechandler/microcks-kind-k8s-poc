# Task 02: Microcks Helm Install

## Context

With the KIND cluster and NGINX Ingress running (Task 01), this task creates the Helm values
files and the install script that deploys Microcks into the cluster.

Microcks is deployed via its official Helm chart (`microcks/microcks`). The chart installs:
- Microcks webapp (Spring Boot application)
- MongoDB (for spec/mock storage)
- Keycloak (for authentication)
- Keycloak PostgreSQL database
- Postman runtime (for test execution)

Two values files are created:
- `values.yaml` — Basic install (REST/OpenAPI mocking only, no async).
- `values-async.yaml` — Extended install with Kafka and AsyncAPI support.

## Prerequisites
- Task 01 complete (KIND cluster running with NGINX Ingress)

## Key Files
- `.cursor/rules/00-project-standards.mdc` — Microcks details (URLs, credentials, namespace)
- `.cursor/rules/10-infra.mdc` — Helm values structure, hostname conventions

## Deliverables

### 1. `helm/values.yaml`

Baseline Helm values for a minimal Microcks install:

```yaml
microcks:
  url: microcks.127.0.0.1.nip.io
  ingressSecretRef: microcks-microcks-ingress-secret

keycloak:
  url: keycloak.127.0.0.1.nip.io
  privateUrl: http://microcks-keycloak.microcks.svc.cluster.local:8080
  ingressSecretRef: microcks-keycloak-ingress-secret
```

Note: The exact Helm value paths should be verified against the latest Microcks Helm chart
documentation. The chart may use slightly different paths depending on version.

### 2. `helm/values-async.yaml`

Extended values that enable Kafka and AsyncAPI support on top of the base values:

```yaml
# Include base values via: helm install ... -f helm/values.yaml -f helm/values-async.yaml

features:
  async:
    enabled: true
    kafka:
      install: true
```

### 3. `scripts/install-microcks.sh`

Bash script that:

1. Adds the Microcks Helm repository:
   ```bash
   helm repo add microcks https://microcks.io/helm
   helm repo update
   ```
2. Creates the `microcks` namespace (if it doesn't exist):
   ```bash
   kubectl create namespace microcks --dry-run=client -o yaml | kubectl apply -f -
   ```
3. Installs Microcks via Helm:
   ```bash
   helm install microcks microcks/microcks \
     --namespace microcks \
     -f "${PROJECT_ROOT}/helm/values.yaml" \
     --wait --timeout 300s
   ```
   Optional: accept a `--async` flag to also pass `-f helm/values-async.yaml`.
4. Waits for all pods in the `microcks` namespace to be ready.
5. Prints access information:
   - Microcks URL: `https://microcks.127.0.0.1.nip.io`
   - Keycloak URL: `https://keycloak.127.0.0.1.nip.io`
   - Default credentials: `admin` / `microcks123`

Script standards:
- `#!/usr/bin/env bash` + `set -euo pipefail`
- Variables at top for namespace, URLs, Helm release name.
- Idempotent: check if the Helm release exists before installing (use `helm list -n microcks`).
- Support `--async` flag: `if [[ "${1:-}" == "--async" ]]; then ...`

## Acceptance Criteria

- [ ] `helm/values.yaml` exists with correct Microcks and Keycloak URLs
- [ ] `helm/values-async.yaml` exists with async/Kafka feature enabled
- [ ] `scripts/install-microcks.sh` is executable
- [ ] Running the script installs Microcks into the `microcks` namespace
- [ ] `kubectl get pods -n microcks` shows all pods Running or Completed
- [ ] `https://microcks.127.0.0.1.nip.io` loads the Microcks UI (may need to accept self-signed cert)
- [ ] Login with `admin` / `microcks123` succeeds
- [ ] Running the script again is idempotent (skips install if release exists)

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/02-microcks-helm.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- .cursor/rules/10-infra.mdc
- AGENTS.md (architecture overview)

Task: Create the Helm values files and Microcks install script per the Deliverables section.

Steps:
1. Create helm/values.yaml with Microcks and Keycloak URL configuration.
2. Create helm/values-async.yaml with Kafka/async feature enabled.
3. Create scripts/install-microcks.sh with Helm repo add, namespace creation, helm install, readiness wait, and access info printout.
4. Make the script executable: chmod +x scripts/install-microcks.sh
5. Verify: with the KIND cluster from Task 01 running, execute the install script and confirm Microcks pods come up.

Key rules:
- The Helm release name is "microcks".
- The namespace is "microcks".
- Use --wait --timeout 300s on helm install.
- The script should support an optional --async flag for Kafka-enabled install.
- Verify the exact Helm value paths against the chart (helm show values microcks/microcks).
```

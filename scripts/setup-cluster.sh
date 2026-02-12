#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
CLUSTER_NAME="microcks-poc"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

NGINX_INGRESS_MANIFEST="https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml"

# ---------------------------------------------------------------------------
# --- Create KIND Cluster ---
# ---------------------------------------------------------------------------
echo "--- Create KIND Cluster ---"

if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo "Cluster '${CLUSTER_NAME}' already exists — skipping creation."
else
    echo "Creating KIND cluster '${CLUSTER_NAME}' from ${PROJECT_ROOT}/kind/cluster.yaml ..."
    kind create cluster \
        --name "${CLUSTER_NAME}" \
        --config "${PROJECT_ROOT}/kind/cluster.yaml"
    echo "Cluster '${CLUSTER_NAME}' created successfully."
fi

# ---------------------------------------------------------------------------
# --- Install NGINX Ingress Controller ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Install NGINX Ingress Controller ---"

echo "Applying NGINX Ingress Controller manifest (KIND-specific) ..."
kubectl apply -f "${NGINX_INGRESS_MANIFEST}"

# ---------------------------------------------------------------------------
# --- Wait for Ingress Controller Readiness ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Wait for Ingress Controller Readiness ---"

echo "Waiting for ingress-nginx controller pod to exist ..."
sleep 10
kubectl wait --namespace ingress-nginx \
    --for=condition=ready pod \
    --selector=app.kubernetes.io/component=controller \
    --timeout=180s
echo "Ingress controller is ready."

# ---------------------------------------------------------------------------
# --- Summary ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Summary ---"
echo "Cluster name : ${CLUSTER_NAME}"
echo "kubectl context : kind-${CLUSTER_NAME}"
echo "Ingress status : $(kubectl get pods -n ingress-nginx -l app.kubernetes.io/component=controller -o jsonpath='{.items[0].status.phase}')"
echo ""
echo "Nodes:"
kubectl get nodes -o wide
echo ""
echo "KIND cluster '${CLUSTER_NAME}' is ready. Proceed with Microcks installation (Task 02)."

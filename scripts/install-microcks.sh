#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
MICROCKS_NS="microcks"
RELEASE_NAME="microcks"
HELM_REPO_NAME="microcks"
HELM_REPO_URL="https://microcks.io/helm"
CHART_REF="${HELM_REPO_NAME}/microcks"

MICROCKS_URL="microcks.127.0.0.1.nip.io"
KEYCLOAK_URL="keycloak.127.0.0.1.nip.io"
DEFAULT_USER="admin"
DEFAULT_PASS="microcks123"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
VALUES_FILE="${PROJECT_ROOT}/helm/values.yaml"
VALUES_ASYNC_FILE="${PROJECT_ROOT}/helm/values-async.yaml"

ASYNC_MODE=false
if [[ "${1:-}" == "--async" ]]; then
    ASYNC_MODE=true
fi

# ---------------------------------------------------------------------------
# --- Add Microcks Helm Repository ---
# ---------------------------------------------------------------------------
echo "--- Add Microcks Helm Repository ---"

helm repo add "${HELM_REPO_NAME}" "${HELM_REPO_URL}" 2>/dev/null || true
helm repo update
echo "Helm repo '${HELM_REPO_NAME}' is up to date."

# ---------------------------------------------------------------------------
# --- Create Namespace ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Create Namespace ---"

kubectl create namespace "${MICROCKS_NS}" --dry-run=client -o yaml | kubectl apply -f -
echo "Namespace '${MICROCKS_NS}' is ready."

# ---------------------------------------------------------------------------
# --- Install Strimzi Operator (async mode only) ---
# ---------------------------------------------------------------------------
if [[ "${ASYNC_MODE}" == true ]]; then
    echo ""
    echo "--- Install Strimzi Operator (async mode) ---"

    kubectl apply -f "https://strimzi.io/install/latest?namespace=${MICROCKS_NS}" -n "${MICROCKS_NS}"
    echo "Strimzi Operator resources applied."

    echo ""
    echo "--- Enable NGINX SSL Passthrough ---"

    kubectl patch -n ingress-nginx deployment/ingress-nginx-controller --type='json' \
        -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--enable-ssl-passthrough"}]' \
        2>/dev/null || echo "SSL passthrough may already be enabled — continuing."
fi

# ---------------------------------------------------------------------------
# --- Install Microcks via Helm ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Install Microcks via Helm ---"

# Check if the Helm release already exists
if helm list -n "${MICROCKS_NS}" -q | grep -q "^${RELEASE_NAME}$"; then
    echo "Helm release '${RELEASE_NAME}' already exists in namespace '${MICROCKS_NS}' — skipping install."
    echo "To upgrade, run: helm upgrade ${RELEASE_NAME} ${CHART_REF} -n ${MICROCKS_NS} -f ${VALUES_FILE} --wait --timeout 300s"
else
    HELM_ARGS=(
        install "${RELEASE_NAME}" "${CHART_REF}"
        --namespace "${MICROCKS_NS}"
        -f "${VALUES_FILE}"
    )

    if [[ "${ASYNC_MODE}" == true ]]; then
        echo "Async mode enabled — including ${VALUES_ASYNC_FILE}"
        HELM_ARGS+=(-f "${VALUES_ASYNC_FILE}")
    fi

    HELM_ARGS+=(--wait --timeout 300s)

    echo "Installing Microcks (this may take a few minutes) ..."
    helm "${HELM_ARGS[@]}"
    echo "Helm install complete."
fi

# ---------------------------------------------------------------------------
# --- Wait for All Pods Ready ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Wait for All Pods Ready ---"

echo "Waiting for all pods in namespace '${MICROCKS_NS}' to be ready (timeout 300s) ..."
kubectl wait --namespace "${MICROCKS_NS}" \
    --for=condition=ready pod \
    --all \
    --timeout=300s

echo "All pods are ready."

# ---------------------------------------------------------------------------
# --- Access Information ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Access Information ---"
echo ""
echo "Microcks is installed and ready!"
echo ""
echo "  Microcks URL  : https://${MICROCKS_URL}"
echo "  Keycloak URL  : https://${KEYCLOAK_URL}"
echo "  Credentials   : ${DEFAULT_USER} / ${DEFAULT_PASS}"
echo ""
echo "Pods:"
kubectl get pods -n "${MICROCKS_NS}"
echo ""
echo "Ingresses:"
kubectl get ingresses -n "${MICROCKS_NS}"
echo ""
echo "NOTE: You may need to accept the self-signed certificate in your browser."
echo "      Open https://${KEYCLOAK_URL} first, then https://${MICROCKS_URL}."

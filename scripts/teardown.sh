#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
CLUSTER_NAME="microcks-poc"

# ---------------------------------------------------------------------------
# --- Teardown KIND Cluster ---
# ---------------------------------------------------------------------------
echo "--- Teardown KIND Cluster ---"

if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo "Deleting KIND cluster '${CLUSTER_NAME}' ..."
    kind delete cluster --name "${CLUSTER_NAME}"
    echo "Cluster '${CLUSTER_NAME}' deleted successfully."
else
    echo "Cluster '${CLUSTER_NAME}' does not exist — nothing to delete."
fi

# ---------------------------------------------------------------------------
# --- Done ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Done ---"
echo "Teardown complete. All resources for '${CLUSTER_NAME}' have been removed."

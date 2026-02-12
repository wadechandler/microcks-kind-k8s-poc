#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# End-to-End Validation Script
#
# Validates the full Microcks stack is working:
#   1. KIND cluster is running
#   2. All pods are healthy
#   3. Microcks UI is reachable
#   4. Keycloak is reachable
#   5. Specs are imported (APIs visible in Microcks)
#   6. Mock endpoints return expected responses
#
# Usage:
#   ./scripts/e2e-validate.sh           # validate everything
#   ./gradlew e2e                       # same, via Gradle
#   make e2e                            # same, via Make
# ---------------------------------------------------------------------------

CLUSTER_NAME="microcks-poc"
MICROCKS_URL="https://microcks.127.0.0.1.nip.io"
KEYCLOAK_URL="https://keycloak.127.0.0.1.nip.io"

PASS=0
FAIL=0
WARN=0

pass() { echo "  PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
warn() { echo "  WARN: $1"; WARN=$((WARN + 1)); }

# ---------------------------------------------------------------------------
echo "--- 1. KIND Cluster ---"
# ---------------------------------------------------------------------------
if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    pass "KIND cluster '${CLUSTER_NAME}' exists"
else
    fail "KIND cluster '${CLUSTER_NAME}' not found"
    echo "  Run: ./gradlew up"
    echo ""
    echo "Cannot continue without the cluster. Exiting."
    exit 1
fi

if kubectl --context "kind-${CLUSTER_NAME}" get nodes 2>/dev/null | grep -q "Ready"; then
    pass "Cluster nodes are Ready"
else
    fail "Cluster nodes not Ready"
fi

# ---------------------------------------------------------------------------
echo ""
echo "--- 2. Pod Health ---"
# ---------------------------------------------------------------------------
EXPECTED_PODS=("microcks" "microcks-keycloak" "microcks-keycloak-postgresql" "microcks-mongodb" "microcks-postman-runtime")
for pod_prefix in "${EXPECTED_PODS[@]}"; do
    pod_status=$(kubectl --context "kind-${CLUSTER_NAME}" get pods -n microcks \
        --field-selector=status.phase=Running \
        -o jsonpath="{.items[?(@.metadata.name matches '${pod_prefix}.*')].status.phase}" 2>/dev/null || true)
    # Simpler check: grep for the pod prefix in running pods
    if kubectl --context "kind-${CLUSTER_NAME}" get pods -n microcks 2>/dev/null | grep "${pod_prefix}" | grep -q "Running"; then
        ready=$(kubectl --context "kind-${CLUSTER_NAME}" get pods -n microcks 2>/dev/null | grep "${pod_prefix}" | awk '{print $2}')
        if [[ "${ready}" == "1/1" ]]; then
            pass "${pod_prefix} is Running (${ready})"
        else
            warn "${pod_prefix} is Running but not fully ready (${ready})"
        fi
    else
        fail "${pod_prefix} is not Running"
    fi
done

# ---------------------------------------------------------------------------
echo ""
echo "--- 3. Ingress ---"
# ---------------------------------------------------------------------------
if kubectl --context "kind-${CLUSTER_NAME}" get pods -n ingress-nginx 2>/dev/null | grep "ingress-nginx-controller" | grep -q "Running"; then
    pass "NGINX Ingress Controller is Running"
else
    fail "NGINX Ingress Controller is not Running"
fi

# ---------------------------------------------------------------------------
echo ""
echo "--- 4. Microcks UI ---"
# ---------------------------------------------------------------------------
microcks_http=$(curl -s -o /dev/null -w "%{http_code}" -k "${MICROCKS_URL}/api/services" --max-time 10 2>/dev/null || echo "000")
if [[ "${microcks_http}" =~ ^(200|302|401)$ ]]; then
    pass "Microcks API reachable (HTTP ${microcks_http})"
else
    fail "Microcks API not reachable (HTTP ${microcks_http})"
fi

# ---------------------------------------------------------------------------
echo ""
echo "--- 5. Keycloak ---"
# ---------------------------------------------------------------------------
keycloak_http=$(curl -s -o /dev/null -w "%{http_code}" -k "${KEYCLOAK_URL}/realms/microcks" --max-time 10 2>/dev/null || echo "000")
if [[ "${keycloak_http}" == "200" ]]; then
    pass "Keycloak reachable (HTTP ${keycloak_http})"
else
    fail "Keycloak not reachable (HTTP ${keycloak_http})"
fi

# ---------------------------------------------------------------------------
echo ""
echo "--- 6. Mock Endpoints ---"
# ---------------------------------------------------------------------------

# Petstore - GET /pets
petstore_http=$(curl -s -o /dev/null -w "%{http_code}" -k "${MICROCKS_URL}/rest/Petstore+API/1.0.0/pets" --max-time 10 2>/dev/null || echo "000")
if [[ "${petstore_http}" == "200" ]]; then
    petstore_body=$(curl -sk "${MICROCKS_URL}/rest/Petstore+API/1.0.0/pets" --max-time 10 2>/dev/null)
    if echo "${petstore_body}" | grep -q "Buddy"; then
        pass "Petstore GET /pets returns mock data (HTTP 200, found 'Buddy')"
    else
        warn "Petstore GET /pets returns HTTP 200 but unexpected body"
    fi
else
    fail "Petstore GET /pets failed (HTTP ${petstore_http}) — specs may not be imported"
    echo "  Run: ./gradlew importSpecs"
fi

# Payment Gateway - POST /payments
payment_post_body=$(curl -sk -X POST "${MICROCKS_URL}/rest/Payment+Gateway+API/1.0.0/payments" \
    -H "Content-Type: application/json" \
    -d '{"amount": 99.99, "currency": "USD", "reference": "e2e-test"}' --max-time 10 2>/dev/null || echo "")
if echo "${payment_post_body}" | grep -q "transactionId"; then
    pass "Payment Gateway POST /payments returns mock with transactionId"
else
    fail "Payment Gateway POST /payments did not return expected mock"
fi

# Payment Gateway - GET /payments/{id}
payment_get_body=$(curl -sk "${MICROCKS_URL}/rest/Payment+Gateway+API/1.0.0/payments/txn-7c3f9a2e-4b1d-4e8a-9f6c-3d2e1a0b5c8d" --max-time 10 2>/dev/null || echo "")
if echo "${payment_get_body}" | grep -q "status"; then
    pass "Payment Gateway GET /payments/{id} returns mock with status"
else
    fail "Payment Gateway GET /payments/{id} did not return expected mock"
fi

# ---------------------------------------------------------------------------
echo ""
echo "═══════════════════════════════════════════════"
echo "  Results: ${PASS} passed, ${FAIL} failed, ${WARN} warnings"
echo "═══════════════════════════════════════════════"

if [[ ${FAIL} -gt 0 ]]; then
    echo ""
    echo "Some checks failed. Review the output above for details."
    exit 1
else
    echo ""
    echo "All checks passed. The Microcks stack is working end-to-end."
    exit 0
fi

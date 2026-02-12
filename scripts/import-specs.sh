#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
MICROCKS_URL="https://microcks.127.0.0.1.nip.io"
KEYCLOAK_URL="https://keycloak.127.0.0.1.nip.io"

# Microcks service account credentials (client_credentials grant).
# These are the defaults shipped with the Microcks Helm chart.
#
# If these stop working after an upgrade:
#   1. Open the Keycloak admin console: ${KEYCLOAK_URL}/admin
#      (default admin credentials: admin / microcks123)
#   2. Switch to the "microcks" realm.
#   3. Navigate to Clients > microcks-serviceaccount > Credentials tab.
#   4. Copy the Client Secret shown there.
CLIENT_ID="microcks-serviceaccount"
CLIENT_SECRET="ab54d329-e435-41ae-a900-ec6b3fe15c54"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SPECS_DIR="${PROJECT_ROOT}/specs"

# ---------------------------------------------------------------------------
# --- Check Prerequisites ---
# ---------------------------------------------------------------------------
echo "--- Check Prerequisites ---"

missing=()
command -v curl >/dev/null 2>&1 || missing+=("curl")
command -v jq   >/dev/null 2>&1 || missing+=("jq")

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "ERROR: Missing required tools: ${missing[*]}"
    echo ""
    echo "Install suggestions:"
    echo "  macOS  : brew install ${missing[*]}"
    echo "  Debian : sudo apt-get install ${missing[*]}"
    echo "  Fedora : sudo dnf install ${missing[*]}"
    exit 1
fi

echo "All prerequisites found (curl, jq)."

# Verify that specs directory contains at least one YAML file
shopt -s nullglob
spec_files=("${SPECS_DIR}"/*.yaml)
shopt -u nullglob

if [[ ${#spec_files[@]} -eq 0 ]]; then
    echo "ERROR: No .yaml files found in ${SPECS_DIR}"
    exit 1
fi

echo "Found ${#spec_files[@]} spec file(s) to import."

# ---------------------------------------------------------------------------
# --- Obtain OAuth2 Access Token ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Obtain OAuth2 Access Token ---"

echo "Requesting token from Keycloak (client_credentials grant) ..."
TOKEN_RESPONSE=$(curl -s -X POST \
    "${KEYCLOAK_URL}/realms/microcks/protocol/openid-connect/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=client_credentials" \
    -d "client_id=${CLIENT_ID}" \
    -d "client_secret=${CLIENT_SECRET}" \
    --insecure)

TOKEN=$(echo "${TOKEN_RESPONSE}" | jq -r '.access_token')

if [[ -z "${TOKEN}" || "${TOKEN}" == "null" ]]; then
    echo "ERROR: Failed to obtain access token from Keycloak."
    echo "Response: ${TOKEN_RESPONSE}"
    echo ""
    echo "Troubleshooting:"
    echo "  1. Is Microcks running? Check: kubectl get pods -n microcks"
    echo "  2. Can you reach Keycloak? Try: curl -k ${KEYCLOAK_URL}/realms/microcks"
    echo "  3. Are the client credentials correct? See comments at top of this script."
    exit 1
fi

echo "Access token obtained successfully."

# ---------------------------------------------------------------------------
# --- Ensure Service Account Has Manager Role ---
# ---------------------------------------------------------------------------
# The Microcks Helm chart creates the service account client in Keycloak but
# does not always assign the 'manager' role needed for artifact uploads.
# We fix this automatically using the Keycloak admin API.

echo ""
echo "--- Ensure Service Account Has Manager Role ---"

KC_ADMIN_PASS=$(kubectl get secret -n microcks microcks-keycloak-admin -o jsonpath='{.data.password}' | base64 -d 2>/dev/null || true)
if [[ -n "${KC_ADMIN_PASS}" ]]; then
    KC_ADMIN_TOKEN=$(curl -s -X POST \
        "${KEYCLOAK_URL}/realms/master/protocol/openid-connect/token" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "grant_type=password&client_id=admin-cli&username=admin&password=${KC_ADMIN_PASS}" \
        --insecure | jq -r '.access_token')

    if [[ -n "${KC_ADMIN_TOKEN}" && "${KC_ADMIN_TOKEN}" != "null" ]]; then
        # Find the microcks-serviceaccount client and microcks-app client
        SA_UUID=$(curl -s "${KEYCLOAK_URL}/admin/realms/microcks/clients?clientId=${CLIENT_ID}" \
            -H "Authorization: Bearer ${KC_ADMIN_TOKEN}" --insecure | jq -r '.[0].id // empty')
        APP_UUID=$(curl -s "${KEYCLOAK_URL}/admin/realms/microcks/clients?clientId=microcks-app" \
            -H "Authorization: Bearer ${KC_ADMIN_TOKEN}" --insecure | jq -r '.[0].id // empty')

        if [[ -n "${SA_UUID}" && -n "${APP_UUID}" ]]; then
            SA_USER_ID=$(curl -s "${KEYCLOAK_URL}/admin/realms/microcks/clients/${SA_UUID}/service-account-user" \
                -H "Authorization: Bearer ${KC_ADMIN_TOKEN}" --insecure | jq -r '.id // empty')
            MANAGER_ROLE=$(curl -s "${KEYCLOAK_URL}/admin/realms/microcks/clients/${APP_UUID}/roles/manager" \
                -H "Authorization: Bearer ${KC_ADMIN_TOKEN}" --insecure)

            if [[ -n "${SA_USER_ID}" && "$(echo "${MANAGER_ROLE}" | jq -r '.name // empty')" == "manager" ]]; then
                curl -s -X POST \
                    "${KEYCLOAK_URL}/admin/realms/microcks/users/${SA_USER_ID}/role-mappings/clients/${APP_UUID}" \
                    -H "Authorization: Bearer ${KC_ADMIN_TOKEN}" \
                    -H "Content-Type: application/json" \
                    -d "[${MANAGER_ROLE}]" --insecure >/dev/null 2>&1
                echo "Manager role assigned to service account."

                # Refresh the SA token now that it has the manager role
                TOKEN=$(curl -s -X POST \
                    "${KEYCLOAK_URL}/realms/microcks/protocol/openid-connect/token" \
                    -H "Content-Type: application/x-www-form-urlencoded" \
                    -d "grant_type=client_credentials&client_id=${CLIENT_ID}&client_secret=${CLIENT_SECRET}" \
                    --insecure | jq -r '.access_token')
                echo "Refreshed access token with manager role."
            fi
        fi
    else
        echo "WARNING: Could not get Keycloak admin token. Role assignment skipped."
        echo "If uploads fail with 403, manually assign the 'manager' role in Keycloak."
    fi
else
    echo "WARNING: Could not read Keycloak admin secret. Role assignment skipped."
fi

# ---------------------------------------------------------------------------
# --- Upload Specs to Microcks ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Upload Specs to Microcks ---"

upload_failures=0
uploaded_specs=()

for spec_file in "${spec_files[@]}"; do
    filename=$(basename "${spec_file}")
    echo ""
    echo "Uploading: ${filename} ..."

    response=$(curl -s -w "\n%{http_code}" -X POST \
        "${MICROCKS_URL}/api/artifact/upload" \
        -H "Authorization: Bearer ${TOKEN}" \
        -F "file=@${spec_file}" \
        --insecure)

    # Split response body and HTTP status code
    http_code=$(echo "${response}" | tail -n1)
    body=$(echo "${response}" | sed '$d')

    if [[ "${http_code}" =~ ^2[0-9][0-9]$ ]]; then
        echo "  SUCCESS (HTTP ${http_code}): ${filename}"
        uploaded_specs+=("${spec_file}")
    else
        echo "  FAILED  (HTTP ${http_code}): ${filename}"
        echo "  Response: ${body}"
        upload_failures=$((upload_failures + 1))
    fi
done

# ---------------------------------------------------------------------------
# --- Import Summary ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Import Summary ---"
echo ""
echo "Total specs : ${#spec_files[@]}"
echo "Succeeded   : ${#uploaded_specs[@]}"
echo "Failed      : ${upload_failures}"

# ---------------------------------------------------------------------------
# --- Mock Endpoints ---
# ---------------------------------------------------------------------------
echo ""
echo "--- Mock Endpoints ---"
echo ""

if [[ ${#uploaded_specs[@]} -gt 0 ]]; then
    echo "Mock endpoints available at:"
    echo ""
    for spec_file in "${uploaded_specs[@]}"; do
        # Extract the API title and version from the OpenAPI info block.
        # We look for the first occurrence of 'title:' and 'version:' after
        # the 'info:' key (lines 2-10 of a standard OpenAPI doc).
        api_title=$(grep -m1 '^\s*title:' "${spec_file}" | sed 's/^[[:space:]]*title:[[:space:]]*//' | sed 's/^["'"'"']//;s/["'"'"']$//')
        api_version=$(grep -m1 '^\s*version:' "${spec_file}" | sed 's/^[[:space:]]*version:[[:space:]]*//' | sed 's/^["'"'"']//;s/["'"'"']$//')

        if [[ -n "${api_title}" && -n "${api_version}" ]]; then
            # Microcks URL-encodes spaces as '+' in the service name
            url_name=$(echo "${api_title}" | sed 's/ /+/g')
            echo "  ${api_title} ${api_version}:"
            echo "    ${MICROCKS_URL}/rest/${url_name}/${api_version}/"
        fi
    done
    echo ""
    echo "NOTE: Use -k (--insecure) with curl to skip certificate verification:"
    echo "  curl -k ${MICROCKS_URL}/rest/Petstore+API/1.0.0/pets"
else
    echo "No specs were uploaded successfully — no mock endpoints to display."
fi

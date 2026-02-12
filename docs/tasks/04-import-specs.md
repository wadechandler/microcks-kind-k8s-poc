# Task 04: Import Specs Script

## Context

With Microcks running (Task 02) and sample specs created (Task 03), this task creates a script
that programmatically imports the OpenAPI specs into Microcks using its REST API.

This demonstrates the pattern a CI pipeline would use to keep mocks in sync with spec changes:
specs are committed to Git, CI uploads them to Microcks, mocks update automatically.

## Prerequisites
- Task 02 complete (Microcks running in the cluster)
- Task 03 complete (OpenAPI specs exist in `specs/`)

## Key Files
- `.cursor/rules/00-project-standards.mdc` — Microcks details (URL, credentials)
- `.cursor/rules/10-infra.mdc` — Script patterns
- `specs/sample-petstore.yaml` — Spec to import
- `specs/sample-payment-gateway.yaml` — Spec to import

## Deliverables

### 1. `scripts/import-specs.sh`

Bash script that:

1. Obtains an OAuth2 access token from Keycloak using the Microcks service account:
   ```bash
   TOKEN=$(curl -s -X POST \
     "https://keycloak.127.0.0.1.nip.io/realms/microcks/protocol/openid-connect/token" \
     -H "Content-Type: application/x-www-form-urlencoded" \
     -d "grant_type=client_credentials" \
     -d "client_id=microcks-serviceaccount" \
     -d "client_secret=ab54d329-e435-41ae-a900-ec6b3fe15c54" \
     --insecure | jq -r '.access_token')
   ```
   Note: The default service account credentials may vary by Microcks version. The script
   should document where to find them (Keycloak admin console under the `microcks` realm).

2. Iterates over all `.yaml` files in the `specs/` directory.

3. For each spec, uploads it to Microcks via the artifact upload API:
   ```bash
   curl -s -X POST \
     "https://microcks.127.0.0.1.nip.io/api/artifact/upload" \
     -H "Authorization: Bearer ${TOKEN}" \
     -F "file=@${spec_file}" \
     --insecure
   ```

4. Prints the result for each upload (success/failure).

5. After all uploads, prints the mock URLs that Microcks generated:
   ```
   Mock endpoints available:
     Petstore API 1.0.0: https://microcks.127.0.0.1.nip.io/rest/Petstore+API/1.0.0/
     Payment Gateway API 1.0.0: https://microcks.127.0.0.1.nip.io/rest/Payment+Gateway+API/1.0.0/
   ```

Script standards:
- `#!/usr/bin/env bash` + `set -euo pipefail`
- Requires `curl` and `jq` (check at start, print install suggestion if missing).
- `--insecure` flag on curl because KIND uses self-signed certs.
- Variables at top for Microcks URL, Keycloak URL, client credentials.

## Acceptance Criteria

- [ ] `scripts/import-specs.sh` is executable
- [ ] Running the script successfully authenticates with Keycloak
- [ ] Both specs are uploaded to Microcks
- [ ] Microcks UI shows the imported APIs (Petstore API 1.0.0, Payment Gateway API 1.0.0)
- [ ] Mock endpoints respond to HTTP requests:
  - `curl -k https://microcks.127.0.0.1.nip.io/rest/Petstore+API/1.0.0/pets` returns mock data
  - `curl -k https://microcks.127.0.0.1.nip.io/rest/Payment+Gateway+API/1.0.0/payments` returns mock data
- [ ] Running the script again re-imports (idempotent — Microcks handles re-upload as an update)

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/04-import-specs.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- .cursor/rules/10-infra.mdc
- specs/sample-petstore.yaml (spec to import)
- specs/sample-payment-gateway.yaml (spec to import)

Task: Create the spec import script per the Deliverables section.

Steps:
1. Create scripts/import-specs.sh that authenticates with Keycloak and uploads specs to Microcks.
2. Make the script executable: chmod +x scripts/import-specs.sh
3. The script must handle the self-signed cert (use --insecure with curl).
4. Print clear success/failure output for each spec.
5. After imports, print the generated mock URLs.
6. Verify: with Microcks running, execute the script and confirm mocks are accessible.

Key rules:
- The Keycloak service account credentials are Microcks defaults. Document where to find them
  if they change (Keycloak admin console > microcks realm > Clients > microcks-serviceaccount).
- The Microcks artifact upload endpoint is POST /api/artifact/upload with multipart file.
- Use jq to parse the token response. Check for jq availability at script start.
- Do NOT hardcode spec filenames — iterate over specs/*.yaml.
```

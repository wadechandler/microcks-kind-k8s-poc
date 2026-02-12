# Task 08: README.md Finalization

## Context

This is the final task. It updates the top-level `README.md` to be a polished "how to run"
guide. The README is the first thing someone sees when they visit the repository — it should
get them from zero to running mocks in under 5 minutes.

The README should follow the same approach as the Temporal notification POC: minimal theory,
focused on "do this, then this, then this", with an access points table and project structure
for orientation.

## Prerequisites
- All previous tasks complete (00-07)

## Key Files
- `README.md` — Current placeholder (just has the repo title and description)
- `AGENTS.md` — Architecture overview (for reference, not duplicated in README)
- `.cursor/rules/00-project-standards.mdc` — Microcks URLs, credentials, cluster name
- `build.gradle` (root) — Gradle task definitions
- `Makefile` — Thin wrapper targets (from Task 07)

## Deliverables

### 1. Updated `README.md`

Replace the current README with a comprehensive but concise guide:

**Sections:**

1. **Title + One-Line Description**
   ```
   # Microcks KIND K8s POC
   A POC for Microcks in KIND to demonstrate API mocking on Kubernetes to a cloud engineering team.
   ```

2. **What is Microcks?**
   - 2-3 sentences: CNCF project, API mocking from specs, supports OpenAPI/AsyncAPI/gRPC/etc.
   - Link to official docs: https://microcks.io

3. **Prerequisites**
   - Docker (running)
   - `kind` (`brew install kind`)
   - `kubectl` (`brew install kubectl`)
   - `helm` (`brew install helm`)
   - Java 25 JDK (recommended: `make setup-env` which uses SDKMAN!)
   - Run `make check` to verify

4. **Quick Start**
   ```bash
   ./gradlew check      # verify tools (or: make check)
   ./gradlew up         # create cluster + deploy Microcks (~3-5 min)
   ./gradlew importSpecs  # import sample API specs
   ```
   That's it. Microcks is running with mock endpoints.
   
   All `./gradlew` commands have `make` equivalents — use whichever you prefer.

5. **Access Points**
   | Service | URL | Credentials |
   |---------|-----|-------------|
   | Microcks UI | https://microcks.127.0.0.1.nip.io | admin / microcks123 |
   | Keycloak | https://keycloak.127.0.0.1.nip.io | admin / microcks123 |

6. **Testing the Mocks**
   ```bash
   # Petstore mock
   curl -k https://microcks.127.0.0.1.nip.io/rest/Petstore+API/1.0.0/pets

   # Payment Gateway mock
   curl -k -X POST https://microcks.127.0.0.1.nip.io/rest/Payment+Gateway+API/1.0.0/payments \
     -H "Content-Type: application/json" \
     -d '{"amount": 99.99, "currency": "USD", "reference": "order-123"}'
   ```

7. **Load Testing**
   ```bash
   ./gradlew :loadtest:gatlingRun                  # all simulations (or: make load-test)
   ./gradlew :loadtest:gatlingRun --simulation mockload.PaymentGatewaySimulation  # specific
   ```
   Reports: `loadtest/build/reports/gatling/`

8. **Tearing Down**
   ```bash
   ./gradlew down       # destroy the KIND cluster (or: make down)
   ```
   Or to just remove Microcks but keep the cluster: `./gradlew clean`

9. **Available Tasks**
   Run `./gradlew help` or `make help` for a full list.

10. **Project Structure**
    Tree of the project with one-line descriptions for each directory/file.

11. **Further Reading**
    - `AGENTS.md` — Architecture details and design decisions
    - `docs/TEAM-PITCH.md` — Summary for cloud engineering team
    - `docs/LOAD-TEST-FINDINGS.md` — Template for load test results
    - Microcks official docs: https://microcks.io/documentation/

## Acceptance Criteria

- [ ] `README.md` covers all 11 sections listed above
- [ ] Quick Start is 3 commands (check, up, import)
- [ ] Access points table has correct URLs and credentials
- [ ] curl examples work against running Microcks mocks
- [ ] All `make` targets mentioned are valid
- [ ] Project structure tree matches actual directory layout
- [ ] No broken links
- [ ] Tone is practical and concise — a developer can go from zero to running in 5 minutes

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/08-readme-finalize.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- AGENTS.md (architecture overview — do NOT duplicate, just reference)
- Makefile (available targets)

Task: Replace the current README.md with a polished how-to-run guide per the Deliverables.

Steps:
1. Read the current README.md.
2. Replace it entirely with the new content covering all 11 sections.
3. Ensure the Quick Start is exactly 3 commands.
4. Include the access points table.
5. Include curl examples for testing mocks.
6. Include the project structure tree (must match actual directory layout).
7. Link to AGENTS.md and docs/ for further reading.

Key rules:
- This is a "how to run" guide, not an architecture document.
- Keep it concise — no one reads a 10-page README.
- The Quick Start should get someone running in under 5 minutes.
- Show ./gradlew commands as primary, with make equivalents noted.
- Project structure must reflect Gradle at root (build.gradle, settings.gradle, gradlew).
- Do NOT change any other files — this is README only.
```

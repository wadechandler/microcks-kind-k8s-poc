# Task 06: Team Documentation

## Context

This task creates two documentation files for the cloud engineering team:

1. **TEAM-PITCH.md** — A concise summary of what Microcks is, why it's a good fit for
   lower-environment mock services, and what capabilities it offers. This is the document
   you'd share with your team to start the conversation.

2. **LOAD-TEST-FINDINGS.md** — A template for documenting load test results. Pre-structured
   with sections for environment, test parameters, results, and conclusions so it's ready
   to fill in after running the Gatling tests.

## Prerequisites
- Task 00 complete (directory structure exists, specifically `docs/`)

## Key Files
- `AGENTS.md` — Architecture overview, Microcks capabilities section
- `.cursor/rules/00-project-standards.mdc` — Project context

## Deliverables

### 1. `docs/TEAM-PITCH.md`

A team-facing document covering:

1. **What is Microcks?**
   - CNCF Sandbox project for API mocking and testing.
   - Ingests specs (OpenAPI, AsyncAPI, gRPC, GraphQL, SOAP) and stands up live mock endpoints.
   - Open source, actively maintained, growing community.

2. **Why Microcks for Lower Environments?**
   - Import vendor/client API specs, get instant mock endpoints.
   - No vendor dependency for mocking — teams own their specs and mocks.
   - Mocks update automatically when specs change (CI pipeline imports new versions).
   - Works with any HTTP client — no SDK or library dependency.

3. **Supported Protocols**
   - REST/OpenAPI (primary use case for this POC)
   - gRPC (protobuf definitions)
   - GraphQL
   - SOAP/WSDL
   - AsyncAPI with Kafka, MQTT, WebSocket, etc.

4. **Deployment Model**
   - Helm chart to any Kubernetes cluster.
   - Operator option for production-grade deployment.
   - This POC uses KIND for local demo; production would use AKS/EKS/GKE.

5. **Key Features for Our Use Case**
   - **Dynamic content templates:** Responses with `{{ randomUUID() }}`, `{{ now() }}`, request-echo.
   - **Stateful mocks:** Mock remembers state across calls (pending → completed pattern).
   - **Custom dispatchers:** Route to different mock responses based on headers, params, body.
   - **Response delays:** Simulate real-world latency per operation.
   - **Conformance testing:** Validate real implementations against the same spec.

6. **How Spec Changes Flow**
   - Diagram: Git repo → CI pipeline → Microcks API import → mocks update.

7. **What This POC Demonstrates**
   - Microcks running on KIND with NGINX Ingress.
   - Two sample APIs (Petstore, Payment Gateway) with mock endpoints.
   - Gatling load tests showing Microcks mock throughput and latency.

### 2. `docs/LOAD-TEST-FINDINGS.md`

A template document with these sections pre-created (content to be filled in after testing):

1. **Environment**
   - Cluster: KIND on macOS (Docker Desktop)
   - Microcks: version, pod count, resource limits
   - Load test runner: Gatling version, JDK version

2. **Test Parameters**
   - Simulation name
   - Injection profile (users, ramp-up, duration)
   - Target endpoints

3. **Results**
   - Throughput (requests/sec)
   - Latency percentiles (p50, p90, p99)
   - Error rate
   - Link to Gatling HTML report

4. **Observations**
   - What worked well
   - Any issues or limitations
   - Microcks-specific behaviors observed

5. **Conclusions**
   - Is Microcks suitable as a mock target under load?
   - Recommendations for production use (replicas, resource tuning, etc.)
   - Next steps

## Acceptance Criteria

- [ ] `docs/TEAM-PITCH.md` exists and covers all 7 sections listed above
- [ ] `docs/LOAD-TEST-FINDINGS.md` exists as a template with all 5 sections
- [ ] TEAM-PITCH is written in a team-friendly tone (not too technical, not too vague)
- [ ] LOAD-TEST-FINDINGS template has placeholder text indicating what to fill in
- [ ] No company-specific or proprietary information in either document

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/06-team-docs.md (this task definition)
- AGENTS.md (architecture overview, Microcks capabilities section)

Task: Create the team documentation files per the Deliverables section.

Steps:
1. Create docs/TEAM-PITCH.md with all 7 sections. Write it as if presenting to a cloud
   engineering team that hasn't heard of Microcks before.
2. Create docs/LOAD-TEST-FINDINGS.md as a template with all 5 sections. Use placeholder
   text like "[Fill in after running tests]" where data will go.

Key rules:
- TEAM-PITCH should be persuasive but honest — acknowledge limitations.
- Keep it concise — aim for 2-3 pages when printed.
- LOAD-TEST-FINDINGS is a template, not a filled-in document.
- Do NOT include any company-specific or proprietary information.
- Do NOT create any code or scripts — this is documentation only.
```

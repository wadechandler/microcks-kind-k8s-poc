# Agent Instructions: Microcks KIND Exploration Lab

> **Origin:** This architecture was designed in a collaborative planning session with Cursor (Feb 2026).
> The plan established the requirements, infrastructure choices, and task decomposition. Individual
> tasks are executed by Builder sub-agents using the task files in `docs/tasks/`.

## Project Summary

This is a Proof-of-Concept demonstrating how to run **Microcks** (a CNCF Sandbox project for API
mocking and testing) on a local **KIND** (Kubernetes in Docker) cluster. The goal is to produce a
shareable repository that a cloud engineering team can use to:

1. Deploy Microcks into a local Kubernetes cluster with a single command.
2. Import OpenAPI specs and get instant mock endpoints.
3. Run Gatling load tests against the mocks to evaluate Microcks' suitability as a
   lower-environment mock service platform.
4. Understand Microcks' capabilities for eventually-consistent downstream simulation,
   dynamic content templates, stateful mocks, and custom dispatchers.

## Architecture Overview

```
                    ┌──────────────────────┐
                    │  Developer / CI      │
                    └──────────┬───────────┘
                               │ https://microcks.127.0.0.1.nip.io
                               ▼
              ┌────────────────────────────────────┐
              │        KIND Cluster (localhost)     │
              │  ┌──────────────────────────────┐  │
              │  │    NGINX Ingress Controller   │  │
              │  └──────────────┬───────────────┘  │
              │                 │                   │
              │  ┌──────────────▼───────────────┐  │
              │  │     microcks namespace        │  │
              │  │                               │  │
              │  │  ┌─────────────────────────┐  │  │
              │  │  │   Microcks Webapp       │  │  │
              │  │  │   (Spring Boot + API)   │  │  │
              │  │  └────┬──────────┬─────────┘  │  │
              │  │       │          │             │  │
              │  │  ┌────▼────┐ ┌──▼──────────┐  │  │
              │  │  │ MongoDB │ │  Keycloak    │  │  │
              │  │  └─────────┘ │  (AuthN)     │  │  │
              │  │              └──┬───────────┘  │  │
              │  │           ┌────▼────┐         │  │
              │  │           │ Postgres │         │  │
              │  │           │ (KC DB)  │         │  │
              │  │           └─────────┘         │  │
              │  │  ┌─────────────────────────┐  │  │
              │  │  │   Postman Runtime       │  │  │
              │  │  └─────────────────────────┘  │  │
              │  └───────────────────────────────┘  │
              └────────────────────────────────────┘
                               ▲
                               │ HTTP to mock endpoints
                    ┌──────────┴───────────┐
                    │  Gatling Load Test   │
                    └──────────────────────┘
```

Key points:

- KIND exposes ports 80/443 on localhost via extra port mappings.
- NGINX Ingress routes to Microcks and Keycloak using `*.127.0.0.1.nip.io` hostnames (no `/etc/hosts` editing).
- Microcks auto-generates mock URLs for every imported API spec.
- Gatling simulations (or any HTTP client) hit mock URLs through the ingress.

## Implementation Phases

### Phase 1: Project Scaffold (Task 00)
**Goal:** Directory structure, Makefile skeleton with `check` target, `.gitignore`.

### Phase 2: Infrastructure (Tasks 01-02)
**Goal:** Running KIND cluster with NGINX Ingress and Microcks deployed via Helm.

Tasks:
1. `kind/cluster.yaml` — KIND cluster config with port mappings for 80/443.
2. `scripts/setup-cluster.sh` — Create cluster, install NGINX Ingress, wait for readiness.
3. `helm/values.yaml` — Microcks Helm values (basic install).
4. `helm/values-async.yaml` — Microcks Helm values with Kafka/async enabled.
5. `scripts/install-microcks.sh` — Add Helm repo, create namespace, install Microcks, wait, print access info.

### Phase 3: API Specs and Import (Tasks 03-04)
**Goal:** Sample OpenAPI specs imported into Microcks with mock endpoints live.

Tasks:
1. `specs/sample-petstore.yaml` — Classic Petstore for quick demo.
2. `specs/sample-payment-gateway.yaml` — Realistic downstream payment API (POST/GET with eventual consistency).
3. `scripts/import-specs.sh` — Authenticate with Microcks API, upload specs programmatically.

### Phase 4: Load Testing (Task 05)
**Goal:** Gatling load test project that exercises Microcks mocks under load.

Tasks:
1. Gradle project in `loadtest/` with `io.gatling.gradle` plugin.
2. `PaymentGatewaySimulation.java` — POST + GET polling pattern.
3. `PetstoreSimulation.java` — Simple smoke test.

### Phase 5: Documentation and Wiring (Tasks 06-08)
**Goal:** Team-ready documentation, complete Makefile, polished README.

Tasks:
1. `docs/TEAM-PITCH.md` — Microcks overview for the cloud engineering team.
2. `docs/LOAD-TEST-FINDINGS.md` — Template for documenting load test results.
3. `scripts/teardown.sh` — Clean destroy.
4. `scripts/e2e-validate.sh` — End-to-end validation (cluster, pods, mocks).
5. Complete Makefile with all targets wired.
6. `README.md` — How-to-run guide (Quick Start, access points, teardown).

## Key Decisions & Rationale

| Decision | Choice | Why |
|----------|--------|-----|
| Local K8s | KIND | Lightweight, Docker-based, no VM overhead, simple port mappings |
| Hostnames | nip.io | No `/etc/hosts` editing, works automatically with 127.0.0.1 |
| Build/Task Engine | Gradle (Groovy DSL) | One tool for orchestration, spec validation, load testing; cross-platform via wrapper |
| Makefile | Bootstrap + Gradle wrapper | Environment setup (SDKMAN!/JDK) natively in Make; lifecycle targets delegate to `./gradlew` |
| Java | JDK 25 via SDKMAN! | Latest JDK; Gradle toolchain compiles Gatling to target 21 |
| Spec Validation | Swagger Parser (Java) | Stays in the Gradle/Java ecosystem; no npx/Node.js dependency |
| Load Testing | Gatling (Gradle composite build) | JVM-native, rich HTML reports, Gradle integration, Java simulations |
| Java Management | SDKMAN! | Consistent across team, `.sdkmanrc` support, multiple JDK versions |
| Microcks Deployment | Helm chart | Official chart, well-maintained, highly configurable |
| Load Test over k6 | Gatling | Team already uses JVM/Gradle; richer reporting; Java simulations more familiar |
| Async Variant | Optional values file | `values-async.yaml` enables Kafka without complicating the default install |

## Microcks Capabilities for "Eventually Consistent Downstream" Use Case

Microcks addresses the scenario of mocking downstream services that exhibit eventual consistency:

- **Stateful mocks**: A mock can track state across requests. A `POST` creates a resource in "pending" state; subsequent `GET` calls return different responses based on that state.
- **Custom dispatchers**: Rules that select which example response to return based on request attributes (headers, query params, body content).
- **Response delays**: Configurable per-operation latency to simulate real downstream response times.
- **Dynamic templates**: Template expressions like `{{ randomUUID() }}`, `{{ now() }}`, and `{{ request.body/fieldName }}` produce unique responses per call.

For fire-and-forget patterns (call a downstream, don't expect to know more), a simple static 200/202 mock response is sufficient. Microcks handles this trivially.

## Cursor Workflow Tips

### Using Cursor Rules
The `.cursor/rules/` directory contains context-specific rules:
- `00-project-standards.mdc` — Always active. Tech stack, project structure, naming conventions.
- `10-infra.mdc` — Active when editing `kind/**`, `helm/**`, `scripts/**`. Infrastructure patterns.
- `20-loadtest.mdc` — Active when editing `loadtest/**`. Gatling/Gradle patterns.

### Using Task Files
Each task in `docs/tasks/` is self-contained:
1. Read the task file — it has context, prerequisites, deliverables, and acceptance criteria.
2. Use the embedded prompt — copy it into a new Cursor chat or sub-agent.
3. Follow the order — check the task index (`docs/tasks/README.md`) for dependencies.
4. Verify before moving on — each task has acceptance criteria.

### Suggested Prompts
For any task, use: "Read `docs/tasks/NN-description.md` and the referenced Key Files. Implement the Deliverables. Verify against the Acceptance Criteria."

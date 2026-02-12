# Microcks: API Mocking for Lower Environments

## What is Microcks?

[Microcks](https://microcks.io/) is an open-source, **CNCF Sandbox** project purpose-built for
API mocking and testing. You give it an API specification — OpenAPI, AsyncAPI, gRPC, GraphQL,
or SOAP — and it stands up **live mock endpoints** automatically. No code generation, no
hand-written stubs, no fragile WireMock JSON.

The project is actively maintained, backed by the Cloud Native Computing Foundation, and has a
growing community across industries that depend on contract-driven development. Microcks runs on
Kubernetes, which makes it a natural fit for teams already operating in that ecosystem.

**In short:** Microcks turns your API specs into running mock services — instantly and
repeatably.

## Why Microcks for Lower Environments?

Lower environments (dev, QA, integration) have a persistent problem: downstream dependencies
are unreliable, unavailable, or expensive to provision. Teams typically work around this with
hand-rolled stubs, shared mock servers that drift out of date, or by simply skipping integration
testing until higher environments.

Microcks addresses this directly:

- **Instant mocks from specs.** Import an OpenAPI YAML and the mock endpoints are live within
  seconds. Every path, method, and example response defined in the spec becomes a callable
  endpoint.
- **No vendor dependency.** Teams own their specs and their mocks. There is no proprietary
  format, no SaaS lock-in, and no licensing cost. The spec files live in your Git repository
  alongside your code.
- **Automatic updates via CI.** When a spec changes, a CI pipeline can re-import it into
  Microcks via its REST API. Mocks stay current without manual intervention.
- **Any HTTP client works.** Mocks are standard HTTP endpoints behind an ingress. There is no
  SDK, no client library, and no special protocol. `curl`, Postman, your application's HTTP
  client — they all work.
- **Shared or isolated.** A single Microcks instance can host mocks for dozens of APIs,
  or teams can spin up dedicated instances per environment.

### Limitations to Be Aware Of

Microcks is not a full service virtualization platform. It does not record and replay live
traffic (though it can import Postman collections). Complex stateful workflows require
careful spec design with multiple examples and custom dispatchers. For teams accustomed to
tools like WireMock with programmatic Java stubs, the declarative spec-driven approach is a
shift — a beneficial one for contract-first teams, but a learning curve nonetheless.

## Supported Protocols

| Protocol | Spec Format | Notes |
|----------|------------|-------|
| **REST** | OpenAPI 3.x / Swagger 2.x | Primary use case for this POC |
| **gRPC** | Protobuf definitions | Mocks gRPC services from `.proto` files |
| **GraphQL** | GraphQL schema + examples | Query and mutation mocking |
| **SOAP** | WSDL + XML examples | Legacy service mocking |
| **Async (Events)** | AsyncAPI 2.x/3.x | Kafka, MQTT, WebSocket, AMQP, NATS, etc. |

REST/OpenAPI is the most mature and widely used path. The async capabilities are compelling
for event-driven architectures but require additional infrastructure (e.g., a Kafka broker),
which this POC supports as an optional configuration.

## Deployment Model

Microcks is deployed as a set of containers — the webapp (Spring Boot), MongoDB, Keycloak
(for authentication), and PostgreSQL (Keycloak's database). The official deployment options are:

- **Helm chart** (`microcks/microcks`) — the standard approach for Kubernetes. This is what
  the POC uses. The chart is well-maintained and highly configurable.
- **Kubernetes Operator** — for production-grade deployments that need automated lifecycle
  management (upgrades, scaling, backup).
- **Docker Compose** — for quick local experimentation without Kubernetes.

For our evaluation:

| Environment | Approach |
|-------------|----------|
| **This POC** | KIND (Kubernetes in Docker) on a developer laptop |
| **Team shared dev** | Dedicated namespace in a dev AKS/EKS/GKE cluster |
| **Production mock service** | Operator-managed deployment with resource limits and monitoring |

The Helm chart accepts a values file, so the same chart works across environments with
different sizing, ingress, and auth configurations.

## Key Features for Our Use Case

### Dynamic Content Templates

Mock responses can include template expressions that produce unique data on every call:

- `{{ randomUUID() }}` — generates a unique ID per response
- `{{ now() }}` — current timestamp
- `{{ request.body/fieldName }}` — echoes values from the request body

This means mock responses are not purely static. A `POST /payments` mock can return a
response with a unique `paymentId` and the `amount` echoed from the request — without
writing any code.

### Stateful Mocks

A mock can track state across requests. The classic pattern: `POST` creates a resource in
`PENDING` state; subsequent `GET` calls return different responses as the resource transitions
to `COMPLETED`. This is essential for simulating eventually-consistent downstream services.

### Custom Dispatchers

Dispatcher rules control which example response to return based on request attributes —
headers, query parameters, URI parts, or body content. For example, a `GET /payments/{id}`
mock can return a `200 OK` for known IDs and a `404 Not Found` for others, all driven by
the spec's example definitions.

### Response Delays

Per-operation latency can be configured to simulate real-world downstream response times.
This is important for load testing — it lets you model realistic scenarios rather than
testing against artificially fast mocks.

### Conformance Testing

The same spec that drives mocking can also validate a real implementation. Microcks can run
the spec's examples against a live endpoint and report which operations conform and which
diverge. This creates a feedback loop: spec drives mocks in dev, then validates the real
service in staging.

## How Spec Changes Flow

The workflow for keeping mocks up to date is straightforward:

```
  ┌─────────────┐      ┌─────────────┐      ┌─────────────────┐      ┌─────────────┐
  │  Developer   │      │   Git Repo  │      │   CI Pipeline   │      │  Microcks   │
  │  edits spec  │─────▶│  spec file  │─────▶│  import step    │─────▶│  mocks      │
  │              │ push │  committed  │ runs │  calls API      │ live │  updated    │
  └─────────────┘      └─────────────┘      └─────────────────┘      └─────────────┘
```

1. A developer updates an OpenAPI spec in the repository.
2. The change is pushed and triggers the CI pipeline.
3. A pipeline step authenticates with the Microcks API and uploads the updated spec.
4. Microcks regenerates mock endpoints from the new spec — immediately available.

There is no manual step between "spec changed" and "mocks updated." This is the key
advantage over hand-maintained mock servers.

## What This POC Demonstrates

This repository is a self-contained proof-of-concept that you can run on your laptop:

1. **Microcks on KIND** — A local Kubernetes cluster with NGINX Ingress, Microcks deployed
   via Helm, accessible at `https://microcks.127.0.0.1.nip.io` (no `/etc/hosts` editing
   needed).

2. **Two sample APIs with live mocks:**
   - **Petstore** — the classic OpenAPI sample, useful for a quick "hello world" demo.
   - **Payment Gateway** — a realistic downstream API with `POST /payments` and
     `GET /payments/{id}`, demonstrating the eventual consistency pattern.

3. **Gatling load tests** — Java-based simulations that exercise the mock endpoints under
   load, producing HTML reports with throughput, latency percentiles, and error rates.
   This answers the question: *"Can Microcks handle realistic traffic volumes as a mock
   target?"*

### Running the POC

```bash
make up              # Create KIND cluster + deploy Microcks
make import          # Import sample API specs
make load-test       # Run Gatling simulations
make down            # Tear everything down
```

The full setup takes a few minutes. Once running, mock endpoints are accessible from any
HTTP client, and the Microcks web UI provides a visual catalog of all imported APIs.

---

*Microcks is a CNCF Sandbox project. For more information, visit
[microcks.io](https://microcks.io/) and the
[GitHub repository](https://github.com/microcks/microcks).*

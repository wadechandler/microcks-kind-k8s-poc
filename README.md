# Microcks KIND K8s POC

A POC for Microcks in KIND to demonstrate API mocking on Kubernetes to a cloud engineering team.

## What is Microcks?

[Microcks](https://microcks.io) is a CNCF Sandbox project for API mocking and testing. Point it at
an OpenAPI, AsyncAPI, gRPC, or GraphQL spec and it instantly generates live mock endpoints — no code
required. This POC deploys Microcks on a local KIND cluster so the team can evaluate it as a
lower-environment mock service platform.

## Prerequisites

| Tool | Install |
|------|---------|
| Docker | [docs.docker.com/get-docker](https://docs.docker.com/get-docker/) |
| `kind` | `brew install kind` |
| `kubectl` | `brew install kubectl` |
| `helm` | `brew install helm` |
| Java 25 JDK | `make setup-env` (uses [SDKMAN!](https://sdkman.io)) |

> Gradle is managed by the included wrapper (`./gradlew`) — no separate install needed.

Verify everything is in place:

```bash
./gradlew check        # or: make check
```

## Quick Start

```bash
./gradlew check        # verify tools are installed       (or: make check)
./gradlew up           # create cluster + deploy Microcks (or: make up)      ~3-5 min
./gradlew importSpecs  # import sample API specs          (or: make import)
```

That's it. Microcks is running with mock endpoints ready to hit.

All `./gradlew` commands have `make` equivalents — use whichever you prefer.

## Access Points

| Service | URL | Credentials |
|---------|-----|-------------|
| Microcks UI | https://microcks.127.0.0.1.nip.io | `admin` / `microcks123` |
| Keycloak | https://keycloak.127.0.0.1.nip.io | `admin` / `microcks123` |

> The cluster uses `*.127.0.0.1.nip.io` hostnames — no `/etc/hosts` editing needed.
> Your browser will show a TLS warning for the self-signed cert; that's expected.

## Testing the Mocks

Once specs are imported, mock endpoints are live at the Microcks ingress:

```bash
# Petstore — list pets
curl -k https://microcks.127.0.0.1.nip.io/rest/Petstore+API/1.0.0/pets

# Payment Gateway — create a payment
curl -k -X POST https://microcks.127.0.0.1.nip.io/rest/Payment+Gateway+API/1.0.0/payments \
  -H "Content-Type: application/json" \
  -d '{"amount": 99.99, "currency": "USD", "reference": "order-123"}'
```

Open the Microcks UI to browse all imported APIs and their auto-generated mock URLs.

## Load Testing

Run Gatling simulations against the mock endpoints:

```bash
./gradlew :loadtest:gatlingRun                                                # all simulations (or: make load-test)
./gradlew :loadtest:gatlingRun --simulation mockload.PaymentGatewaySimulation  # payment only   (or: make load-test-payment)
```

HTML reports are generated in `loadtest/build/reports/gatling/`.

## Tearing Down

```bash
./gradlew down         # destroy the KIND cluster entirely  (or: make down)
```

To uninstall Microcks but keep the cluster running:

```bash
./gradlew clean        # remove Microcks, keep cluster      (or: make clean)
```

## Available Tasks

Run `./gradlew help` or `make help` for the full categorized list. Key tasks:

| Gradle | Make | Description |
|--------|------|-------------|
| `./gradlew check` | `make check` | Verify required tools |
| `./gradlew up` | `make up` | Create cluster + deploy Microcks |
| `./gradlew down` | `make down` | Destroy the KIND cluster |
| `./gradlew importSpecs` | `make import` | Import API specs |
| `./gradlew status` | `make status` | Show cluster and pod status |
| `./gradlew clean` | `make clean` | Uninstall Microcks, keep cluster |
| `./gradlew validateSpecs` | `make validate-specs` | Validate OpenAPI specs |
| `./gradlew :loadtest:gatlingRun` | `make load-test` | Run all Gatling simulations |
| `./gradlew e2e` | `make e2e` | End-to-end validation |
| — | `make setup-env` | Install JDK via SDKMAN! |

## Project Structure

```
microcks-kind-k8s-poc/
├── build.gradle                        # Root Gradle build (orchestration + validation)
├── settings.gradle                     # Includes loadtest/ as composite build
├── gradlew / gradlew.bat              # Gradle wrapper
├── Makefile                            # Thin wrapper — delegates to ./gradlew
├── .sdkmanrc                           # Java 25 for SDKMAN!
├── .gitignore
├── AGENTS.md                           # Architecture overview and design decisions
├── LICENSE
├── README.md                           # This file
│
├── gradle/wrapper/
│   └── gradle-wrapper.properties       # Gradle wrapper config
│
├── kind/
│   └── cluster.yaml                    # KIND cluster config (port mappings)
│
├── helm/
│   ├── values.yaml                     # Microcks Helm values (basic install)
│   └── values-async.yaml              # Microcks Helm values (with Kafka/async)
│
├── specs/
│   ├── sample-petstore.yaml            # OpenAPI 3.0 — Petstore sample
│   └── sample-payment-gateway.yaml    # OpenAPI 3.0 — Payment Gateway sample
│
├── scripts/
│   ├── setup-cluster.sh                # Create KIND cluster + install NGINX Ingress
│   ├── install-microcks.sh            # Helm install Microcks
│   ├── import-specs.sh                # Import specs via Microcks API
│   ├── e2e-validate.sh               # End-to-end validation
│   └── teardown.sh                    # Destroy cluster
│
├── loadtest/                           # Gatling subproject (composite build)
│   ├── build.gradle                    # Gatling plugin config
│   ├── settings.gradle                # rootProject.name = 'loadtest'
│   ├── README.md                       # Load test documentation
│   └── src/gatling/
│       ├── java/mockload/
│       │   ├── PaymentGatewaySimulation.java
│       │   └── PetstoreSimulation.java
│       └── resources/
│           ├── gatling.conf            # Gatling configuration
│           └── logback.xml            # Logging config
│
└── docs/
    ├── TEAM-PITCH.md                   # Microcks summary for the cloud engineering team
    ├── LOAD-TEST-FINDINGS.md          # Template for load test results
    └── tasks/                          # Self-contained task definitions
        ├── README.md                   # Task index and workflow guide
        ├── 00-project-scaffold.md
        ├── 01-kind-cluster.md
        ├── 02-microcks-helm.md
        ├── 03-sample-specs.md
        ├── 04-import-specs.md
        ├── 05-gatling-loadtest.md
        ├── 06-team-docs.md
        ├── 07-teardown-makefile.md
        └── 08-readme-finalize.md
```

## Further Reading

- [AGENTS.md](AGENTS.md) — Architecture details, design decisions, and Cursor workflow tips
- [docs/TEAM-PITCH.md](docs/TEAM-PITCH.md) — Microcks overview for the cloud engineering team
- [docs/LOAD-TEST-FINDINGS.md](docs/LOAD-TEST-FINDINGS.md) — Template for documenting load test results
- [Microcks official documentation](https://microcks.io/documentation/)

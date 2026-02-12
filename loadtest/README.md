# Load Tests — Gatling vs Microcks Mocks

This subproject contains [Gatling](https://gatling.io/) load test simulations that exercise
Microcks mock endpoints. It is included in the root project as a **composite build** and uses
the root Gradle wrapper — there is no separate `gradlew` here.

## Simulations

| Simulation | Description |
|---|---|
| `mockload.PaymentGatewaySimulation` | POST to create a payment, pause, GET to poll status. Ramps 10 users over 30s then sustains 5 users/sec for 60s. |
| `mockload.PetstoreSimulation` | GET list of pets, pause, GET a single pet. Ramps 5 users over 15s. |

## Prerequisites

- **Java 21+** (the Gradle toolchain targets 21; JDK 25 via SDKMAN! works fine)
- **Microcks running** on the KIND cluster with specs imported (see root README)
- Mock endpoints accessible at `http://microcks.127.0.0.1.nip.io`

## Running from the project root

All commands are run from the **repository root**, not from `loadtest/`.

### Run all simulations

```bash
./gradlew :loadtest:gatlingRun
```

### Run a specific simulation

```bash
./gradlew :loadtest:gatlingRun --simulation mockload.PaymentGatewaySimulation
./gradlew :loadtest:gatlingRun --simulation mockload.PetstoreSimulation
```

### Via Make (if wired)

```bash
make load-test                # all simulations
make load-test-payment        # PaymentGatewaySimulation only
```

### Override the base URL

```bash
./gradlew :loadtest:gatlingRun -DbaseUrl=http://localhost:8080
```

## Reports

Gatling generates HTML reports after each run:

```
loadtest/build/reports/gatling/
```

Open the `index.html` in the timestamped subdirectory to view results.

## Compile only (no execution)

```bash
./gradlew :loadtest:gatlingClasses
```

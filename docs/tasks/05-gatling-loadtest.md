# Task 05: Gatling Load Test Project

## Context

This task creates the Gatling load test subproject in `loadtest/`. It is included in the root
build as a **composite build** (via `includeBuild` in the root `settings.gradle`), so the root
Gradle wrapper at the project root drives everything. There is no separate `gradlew` in `loadtest/`.

The load tests answer the key question: **Can Microcks handle being a mock target under load?**

Practical expectations:
- Microcks is a Spring Boot app backed by MongoDB; it handles moderate concurrent load
  (hundreds to low-thousands of RPS on a single pod).
- Dynamic template responses add marginal overhead vs. static examples.
- For this POC, the load tests demonstrate the pattern and produce Gatling's HTML reports.

## Prerequisites
- Task 00 complete (root Gradle build with wrapper exists, `loadtest/` directory exists,
  `settings.gradle` already has `includeBuild('loadtest')`)

## Key Files
- `.cursor/rules/20-loadtest.mdc` — Gatling patterns, URL conventions, Gradle standards
- `.cursor/rules/00-project-standards.mdc` — General naming conventions
- `settings.gradle` (root) — Already includes `loadtest/` as a composite build
- `AGENTS.md` — Architecture overview

## Deliverables

### 1. `loadtest/build.gradle`

Groovy DSL build script. This is the subproject build — it applies the Gatling plugin:

```groovy
plugins {
    id 'io.gatling.gradle' version '3.13.4'
}

repositories {
    mavenCentral()
}

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(21)
    }
}
```

Note: Verify the latest `io.gatling.gradle` plugin version at the Gradle Plugin Portal
before using. The version above is an example — use the latest stable.

### 2. `loadtest/settings.gradle`

Required for the composite build to work:

```groovy
rootProject.name = 'loadtest'
```

Note: This is intentionally minimal. The root `settings.gradle` includes this project via
`includeBuild('loadtest')`. The `rootProject.name` here must match what the root build
references.

### 3. `loadtest/src/gatling/java/mockload/PaymentGatewaySimulation.java`

A Gatling simulation that:

1. Defines the base URL from a system property or default (`http://microcks.127.0.0.1.nip.io`).
2. **Scenario: "Payment Flow"**
   - `POST /rest/Payment+Gateway+API/1.0.0/payments` with a JSON body
     (`{ "amount": 99.99, "currency": "USD", "reference": "order-123" }`).
   - Check for 200 or 201 or 202 status (Microcks may return different codes based on examples).
   - Extract `transactionId` from the response using `jsonPath`.
   - Pause 1-2 seconds.
   - `GET /rest/Payment+Gateway+API/1.0.0/payments/txn-abc-123` (use a known example ID
     since Microcks returns static mock data).
   - Check for 200 status.
3. **Injection profile:** Ramp 10 users over 30 seconds, then constant 5 users/sec for 60 seconds.
4. **Assertions:** Global success rate > 95%, mean response time < 500ms.

### 4. `loadtest/src/gatling/java/mockload/PetstoreSimulation.java`

A simpler simulation:

1. **Scenario: "Browse Pets"**
   - `GET /rest/Petstore+API/1.0.0/pets` — list pets.
   - Pause 1 second.
   - `GET /rest/Petstore+API/1.0.0/pets/1` — get a specific pet.
2. **Injection:** Ramp 5 users over 15 seconds.
3. **Assertions:** Global success rate > 95%.

### 5. `loadtest/src/gatling/resources/gatling.conf`

```hocon
gatling {
  http {
    baseUrl = "http://microcks.127.0.0.1.nip.io"
    acceptHeader = "application/json"
    contentTypeHeader = "application/json"
  }
}
```

### 6. `loadtest/src/gatling/resources/logback.xml`

Standard Gatling logback config at INFO level:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
  <appender name="CONSOLE" class="ch.qos.logback.core.ConsoleAppender">
    <encoder>
      <pattern>%d{HH:mm:ss.SSS} [%-5level] %logger{36} - %msg%n</pattern>
    </encoder>
  </appender>
  <root level="INFO">
    <appender-ref ref="CONSOLE"/>
  </root>
</configuration>
```

### 7. `loadtest/README.md`

Short README for the loadtest subproject:
- What it is (Gatling load tests against Microcks mocks)
- Prerequisites (Java 21+, Microcks running with specs imported)
- How to run from project root:
  - `./gradlew :loadtest:gatlingRun` (all simulations)
  - `./gradlew :loadtest:gatlingRun --simulation mockload.PaymentGatewaySimulation`
  - Or via Make: `make load-test`, `make load-test-payment`
- Where reports go: `loadtest/build/reports/gatling/`

## Acceptance Criteria

- [ ] `loadtest/build.gradle` exists with Gatling plugin applied
- [ ] `loadtest/settings.gradle` exists with `rootProject.name = 'loadtest'`
- [ ] No separate `gradlew` in `loadtest/` — uses the root wrapper
- [ ] `./gradlew :loadtest:tasks` lists Gatling tasks (run from project root)
- [ ] `./gradlew :loadtest:gatlingClasses` compiles the simulations without errors
- [ ] With Microcks running and specs imported, `./gradlew :loadtest:gatlingRun` produces HTML reports
- [ ] Reports are generated in `loadtest/build/reports/gatling/`
- [ ] `loadtest/README.md` exists with run instructions referencing root wrapper

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/05-gatling-loadtest.md (this task definition)
- .cursor/rules/20-loadtest.mdc
- .cursor/rules/00-project-standards.mdc
- build.gradle (root — to understand the composite build structure)
- settings.gradle (root — already has includeBuild for loadtest)

Task: Create the Gatling load test subproject per the Deliverables section.

Steps:
1. Create loadtest/build.gradle with the io.gatling.gradle plugin (verify latest version).
2. Create loadtest/settings.gradle with rootProject.name = 'loadtest'.
3. Do NOT generate a separate Gradle wrapper in loadtest/ — the root wrapper is used.
4. Create the Gatling simulation classes:
   - src/gatling/java/mockload/PaymentGatewaySimulation.java
   - src/gatling/java/mockload/PetstoreSimulation.java
5. Create src/gatling/resources/gatling.conf and logback.xml.
6. Create loadtest/README.md.
7. Verify from project root: ./gradlew :loadtest:gatlingClasses compiles without errors.

Key rules:
- Use Groovy DSL (not Kotlin DSL) for build.gradle.
- Use Java (not Scala or Kotlin) for simulations.
- Package is "mockload".
- Java toolchain targets 21.
- Mock URLs follow the Microcks pattern: /rest/<API+Name>/<Version>/<path>
- Spaces in API names are URL-encoded as + in the mock path.
- NO separate gradlew in loadtest/ — this is a composite build included from root.
```

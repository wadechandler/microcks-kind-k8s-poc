# Task 03: Sample OpenAPI Specs

## Context

This task creates two OpenAPI 3.0 specification files that will be imported into Microcks to
generate mock endpoints. The specs include inline `examples` which Microcks uses to auto-generate
meaningful mock responses without any extra configuration.

This task also adds a `validateSpecs` Gradle task to the root `build.gradle` that uses the
Swagger Parser library to validate the specs programmatically. This keeps validation in the
Gradle/Java ecosystem — no npx or Node.js dependencies needed.

Two specs are included:
1. **Petstore** — The classic sample API for a quick "hello world" demo.
2. **Payment Gateway** — A realistic downstream payment API that models the "eventually consistent"
   pattern: submit a payment (get 202 Accepted), then poll for status.

## Prerequisites
- Task 00 complete (directory structure exists, root `build.gradle` exists)

## Key Files
- `.cursor/rules/00-project-standards.mdc` — Naming conventions for spec files
- `AGENTS.md` — "Eventually Consistent Downstream" use case description
- `build.gradle` (root) — To add the `validateSpecs` task and Swagger Parser dependency

## Deliverables

### 1. `specs/sample-petstore.yaml`

A minimal OpenAPI 3.0 Petstore spec with:
- `info.title`: `Petstore API`
- `info.version`: `1.0.0`
- Operations:
  - `GET /pets` — List all pets. Example response: array of 2-3 pet objects.
  - `GET /pets/{id}` — Get a pet by ID. Example response: single pet object.
  - `POST /pets` — Create a pet. Example request body and 201 response.
- Each operation must have an `examples` block (or `example` inline) so Microcks can
  generate mock responses automatically.
- Pet schema: `{ id: integer, name: string, tag: string }`

### 2. `specs/sample-payment-gateway.yaml`

A realistic OpenAPI 3.0 spec for a downstream payment gateway with:
- `info.title`: `Payment Gateway API`
- `info.version`: `1.0.0`
- Operations:
  - `POST /payments` — Submit a payment.
    - Request body: `{ amount: number, currency: string, reference: string }`
    - Response 202 Accepted: `{ transactionId: string, status: "pending", createdAt: string }`
    - Include an example with a realistic transaction ID.
  - `GET /payments/{id}` — Check payment status.
    - Response 200: `{ transactionId: string, status: string, amount: number, currency: string, createdAt: string, updatedAt: string }`
    - Include **multiple named examples** to demonstrate Microcks' dispatcher capability:
      - `pending` — status is "pending"
      - `completed` — status is "completed"
      - `failed` — status is "failed", includes an `error` field
- This spec directly models the "fire-and-forget + poll for status" pattern described in AGENTS.md.
- Each response must have named `examples` (not just `example`) so Microcks offers multiple
  mock responses that can be selected via dispatchers.

### Important: Microcks Example Format

For Microcks to properly generate mocks, examples must be structured as **named examples** in
the `responses` section:

```yaml
responses:
  '200':
    description: Payment status
    content:
      application/json:
        schema:
          $ref: '#/components/schemas/PaymentStatus'
        examples:
          pending:
            summary: Payment is pending
            value:
              transactionId: "txn-abc-123"
              status: "pending"
              amount: 99.99
              currency: "USD"
              createdAt: "2026-02-11T10:00:00Z"
              updatedAt: "2026-02-11T10:00:00Z"
          completed:
            summary: Payment completed
            value:
              transactionId: "txn-abc-123"
              status: "completed"
              amount: 99.99
              currency: "USD"
              createdAt: "2026-02-11T10:00:00Z"
              updatedAt: "2026-02-11T10:01:30Z"
```

### 3. `validateSpecs` Gradle task

Add a `validateSpecs` task to the root `build.gradle` that uses the Swagger Parser library to
parse and validate all OpenAPI specs in `specs/`. This integrates spec validation into the
Gradle lifecycle — no external tools needed.

Add to the root `build.gradle`:

```groovy
// Add a buildscript or standalone configuration for Swagger Parser
configurations {
    openapi
}

dependencies {
    openapi 'io.swagger.parser.v3:swagger-parser:2.1.25'
}

tasks.register('validateSpecs', JavaExec) {
    group = 'Microcks POC'
    description = 'Validate OpenAPI specs in specs/'
    classpath = configurations.openapi
    mainClass = 'io.swagger.v3.parser.OpenAPIV3Parser'
    // Since OpenAPIV3Parser doesn't have a main() we use a Groovy script approach instead
}
```

Actually, a simpler approach using Gradle's built-in Groovy scripting:

```groovy
tasks.register('validateSpecs') {
    group = 'Microcks POC'
    description = 'Validate OpenAPI specs in specs/'
    doLast {
        def specDir = file("${projectDir}/specs")
        def specs = specDir.listFiles()?.findAll { it.name.endsWith('.yaml') || it.name.endsWith('.yml') }
        if (!specs) {
            println 'No spec files found in specs/'
            return
        }
        // Use Swagger Parser on the classpath
        def parser = new io.swagger.v3.parser.OpenAPIV3Parser()
        def hasErrors = false
        specs.each { specFile ->
            println "Validating ${specFile.name}..."
            def result = parser.readLocation(specFile.absolutePath, null, null)
            if (result.messages?.size() > 0) {
                result.messages.each { println "  WARNING: ${it}" }
            }
            if (result.openAPI == null) {
                println "  FAILED: Could not parse ${specFile.name}"
                hasErrors = true
            } else {
                def api = result.openAPI
                println "  OK: ${api.info.title} v${api.info.version} (${api.paths?.size() ?: 0} paths)"
            }
        }
        if (hasErrors) {
            throw new GradleException('One or more specs failed validation')
        }
        println 'All specs valid.'
    }
}
```

For this to work, the Swagger Parser needs to be on the buildscript classpath:

```groovy
buildscript {
    repositories {
        mavenCentral()
    }
    dependencies {
        classpath 'io.swagger.parser.v3:swagger-parser:2.1.25'
    }
}
```

Note: Verify the latest Swagger Parser version before using. The `2.1.25` above is an example.

## Acceptance Criteria

- [ ] `specs/sample-petstore.yaml` is valid OpenAPI 3.0
- [ ] `specs/sample-payment-gateway.yaml` is valid OpenAPI 3.0
- [ ] Both specs have `info.title` and `info.version` set
- [ ] All operations have inline `examples` (named examples preferred)
- [ ] Payment Gateway spec has multiple named examples for `GET /payments/{id}` (pending, completed, failed)
- [ ] `./gradlew validateSpecs` parses both specs and prints OK for each
- [ ] `make validate-specs` works (delegates to `./gradlew validateSpecs`)

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/03-sample-specs.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- AGENTS.md (architecture overview, especially the "Eventually Consistent Downstream" section)
- build.gradle (root — to add the validateSpecs task)

Task: Create two OpenAPI 3.0 spec files and add a Gradle validation task per the Deliverables.

Steps:
1. Create specs/sample-petstore.yaml with GET /pets, GET /pets/{id}, POST /pets operations.
   Include inline examples for every operation.
2. Create specs/sample-payment-gateway.yaml with POST /payments (202 Accepted) and
   GET /payments/{id} (200 with multiple named examples: pending, completed, failed).
3. Add a buildscript block to build.gradle with the Swagger Parser dependency.
4. Add the validateSpecs task to build.gradle that parses and validates all YAML files in specs/.
5. Verify: ./gradlew validateSpecs parses both specs and prints OK.

Key rules:
- API names and versions must be set in info.title and info.version — Microcks uses these
  to construct mock URL paths.
- All examples must have realistic values (not placeholder text).
- The Payment Gateway spec is the primary demo piece — make it thorough.
- Use named examples (the `examples` key with named entries, not just `example`).
- The validateSpecs task uses Swagger Parser from the buildscript classpath.
- Verify the latest Swagger Parser version before hardcoding.
- Do NOT import specs into Microcks — that's Task 04.
```

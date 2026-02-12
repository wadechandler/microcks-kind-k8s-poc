# Task 00: Project Scaffold

## Context

This is the first task — it creates the directory structure, the root Gradle build with wrapper,
a thin Makefile that delegates to Gradle, and ensures the project is ready for subsequent tasks.

**Key architectural decisions:**

- **Gradle** is the primary build/task engine for infrastructure lifecycle, spec validation,
  and load testing.
- **Make** has two roles: (1) thin wrapper that delegates lifecycle commands to `./gradlew`,
  and (2) environment bootstrapping that Gradle can't do itself (SDKMAN!, JDK setup,
  pre-flight checks that must run before a JVM exists).
- `make setup-env` and `make check` are native Make targets (no Gradle). Everything else
  delegates to `./gradlew`.

The root `build.gradle` defines Exec tasks that call shell scripts (for infra) and will later
include the `loadtest/` subproject (Task 05) and a `validateSpecs` task (Task 03). Task 00
creates the skeleton with placeholder tasks; subsequent tasks fill in the real implementations.

No infrastructure is deployed here. This is purely filesystem and build scaffolding.

## Prerequisites
- None (this is the first task).
- Java 25 JDK must be available to generate the Gradle wrapper (or use `make setup-env` first).

## Key Files
- `AGENTS.md` — Architecture overview and project structure
- `.cursor/rules/00-project-standards.mdc` — Naming conventions and project structure

## Deliverables

### 1. Directory Structure

Create the following empty directories (use placeholder `.gitkeep` files where needed to ensure
Git tracks them):

```
kind/
helm/
specs/
scripts/
loadtest/
docs/
```

### 2. Root `build.gradle`

Groovy DSL build script at the project root. This is the orchestration build — it does NOT
apply any Java/application plugins itself. It defines Exec tasks that call shell scripts and
utility tasks for the project lifecycle.

```groovy
// Root build — orchestrates infrastructure and project lifecycle via Gradle tasks.
// The loadtest/ subproject (included via settings.gradle) handles Gatling load tests.

defaultTasks 'help'

tasks.register('help') {
    group = 'Microcks POC'
    description = 'Show available tasks'
    doLast {
        println ''
        println 'Microcks KIND Lab — Available Tasks:'
        println '─'.multiply(50)
        tasks.findAll { it.group == 'Microcks POC' }
              .sort { it.name }
              .each { println "  ./gradlew ${it.name.padRight(22)} ${it.description}" }
        println ''
    }
}

tasks.register('check', Exec) {
    group = 'Microcks POC'
    description = 'Verify all required tools are installed'
    commandLine 'bash', '-c', '''
        echo "--- Checking required tools ---"
        command -v docker >/dev/null 2>&1 && echo "  docker: $(docker --version)" || echo "  docker: NOT FOUND (install: https://docs.docker.com/get-docker/)"
        command -v kind >/dev/null 2>&1 && echo "  kind: $(kind version)" || echo "  kind: NOT FOUND (install: brew install kind)"
        command -v kubectl >/dev/null 2>&1 && echo "  kubectl: $(kubectl version --client 2>/dev/null | head -1)" || echo "  kubectl: NOT FOUND (install: brew install kubectl)"
        command -v helm >/dev/null 2>&1 && echo "  helm: $(helm version --short)" || echo "  helm: NOT FOUND (install: brew install helm)"
        command -v java >/dev/null 2>&1 && echo "  java: $(java -version 2>&1 | head -1)" || echo "  java: NOT FOUND (install: sdk install java 25-open or brew install openjdk@21)"
        echo "  gradle: managed by wrapper (no install needed)"
        echo "--- Done ---"
    '''
    // Don't fail the build if a tool is missing — just report
    ignoreExitValue = true
}

tasks.register('setupCluster', Exec) {
    group = 'Microcks POC'
    description = 'Create KIND cluster and install NGINX Ingress'
    commandLine 'bash', "${projectDir}/scripts/setup-cluster.sh"
}

tasks.register('installMicrocks', Exec) {
    group = 'Microcks POC'
    description = 'Deploy Microcks via Helm'
    commandLine 'bash', "${projectDir}/scripts/install-microcks.sh"
    dependsOn 'setupCluster'
}

tasks.register('up') {
    group = 'Microcks POC'
    description = 'Full stack: create cluster + deploy Microcks'
    dependsOn 'installMicrocks'
}

tasks.register('down', Exec) {
    group = 'Microcks POC'
    description = 'Destroy the KIND cluster'
    commandLine 'bash', "${projectDir}/scripts/teardown.sh"
}

tasks.register('importSpecs', Exec) {
    group = 'Microcks POC'
    description = 'Import API specs into Microcks'
    commandLine 'bash', "${projectDir}/scripts/import-specs.sh"
}

tasks.register('status', Exec) {
    group = 'Microcks POC'
    description = 'Show cluster and pod status'
    commandLine 'bash', '-c', """
        echo "--- KIND Cluster ---"
        kind get clusters 2>/dev/null || echo "No clusters found"
        echo ""
        echo "--- Nodes ---"
        kubectl get nodes 2>/dev/null || echo "Cluster not accessible"
        echo ""
        echo "--- Microcks Pods ---"
        kubectl get pods -n microcks 2>/dev/null || echo "Microcks namespace not found"
        echo ""
        echo "--- Access URLs ---"
        echo "  Microcks:  https://microcks.127.0.0.1.nip.io"
        echo "  Keycloak:  https://keycloak.127.0.0.1.nip.io"
        echo "  Credentials: admin / microcks123"
    """
    ignoreExitValue = true
}

tasks.register('clean', Exec) {
    group = 'Microcks POC'
    description = 'Uninstall Microcks but keep the cluster'
    commandLine 'bash', '-c', '''
        echo "--- Uninstalling Microcks ---"
        helm uninstall microcks -n microcks 2>/dev/null || echo "Microcks release not found"
        kubectl delete namespace microcks 2>/dev/null || echo "Namespace not found"
        echo "--- Done (cluster still running) ---"
    '''
    ignoreExitValue = true
}
```

Note: The `setupCluster`, `installMicrocks`, `importSpecs`, `down` tasks will fail until their
scripts are created in Tasks 01, 02, 04, and 07. That's expected — the Gradle build is the
skeleton that gets wired up by subsequent tasks.

### 3. Root `settings.gradle`

```groovy
rootProject.name = 'microcks-kind-k8s-poc'

// The loadtest/ subproject is included as a composite build so it can have
// its own plugins block (Gatling plugin) independent of the root build.
includeBuild('loadtest') {
    dependencySubstitution {
    }
}
```

Note: The `includeBuild` for `loadtest/` will produce a warning until Task 05 creates
`loadtest/settings.gradle`. That's fine — Gradle handles missing included builds gracefully
during development.

### 4. Gradle Wrapper

Generate the Gradle wrapper at the project root:
```bash
gradle wrapper --gradle-version 8.12
```
This creates `gradlew`, `gradlew.bat`, and `gradle/wrapper/` with the wrapper jar and properties.

### 5. Makefile

The Makefile serves two roles:
1. **Environment bootstrap** — `setup-env` and `check` are native Make targets (no JVM needed).
2. **Gradle wrapper** — all other targets delegate to `./gradlew`.

```makefile
# Makefile — environment bootstrap + Gradle delegation.
#
# Targets that DON'T need Java/Gradle (run natively):
#   make setup-env    — install JDK via SDKMAN!, source environment
#   make check        — verify all required tools
#
# Everything else delegates to ./gradlew:
#   make up, make down, make import, etc.

.DEFAULT_GOAL := help

GRADLEW := ./gradlew --console=plain -q

.PHONY: help setup-env check up down import status load-test load-test-payment clean validate-specs

help: ## Show available tasks
	@echo ""
	@echo "Microcks KIND Lab — Available Targets:"
	@echo "────────────────────────────────────────────────"
	@echo "  Environment (native — no JVM needed):"
	@echo "    make setup-env          Set up JDK via SDKMAN!"
	@echo "    make check              Verify all required tools"
	@echo ""
	@echo "  Lifecycle (delegates to ./gradlew):"
	@echo "    make up                 Create cluster + deploy Microcks"
	@echo "    make down               Destroy the KIND cluster"
	@echo "    make import             Import API specs into Microcks"
	@echo "    make status             Show cluster and pod status"
	@echo "    make clean              Uninstall Microcks, keep cluster"
	@echo ""
	@echo "  Testing (delegates to ./gradlew):"
	@echo "    make load-test          Run all Gatling simulations"
	@echo "    make load-test-payment  Run Payment Gateway simulation"
	@echo "    make validate-specs     Validate OpenAPI specs"
	@echo ""

setup-env: ## Set up Java JDK via SDKMAN!
	@echo "--- Setting up development environment ---"
	@if command -v sdk >/dev/null 2>&1; then \
		echo "SDKMAN! found. Running sdk env install..."; \
		bash -c "source \"$$HOME/.sdkman/bin/sdkman-init.sh\" && sdk env install"; \
	else \
		echo "SDKMAN! not found."; \
		echo "Install: curl -s \"https://get.sdkman.io\" | bash"; \
		echo "Then:    source \"$$HOME/.sdkman/bin/sdkman-init.sh\""; \
		echo "Then:    make setup-env"; \
		exit 1; \
	fi
	@echo "--- Done. Run 'sdk env' in your shell to activate. ---"

check: ## Verify all required tools are installed
	@echo "--- Checking required tools ---"
	@command -v docker >/dev/null 2>&1 && echo "  docker: $$(docker --version)" || echo "  docker: NOT FOUND (install: https://docs.docker.com/get-docker/)"
	@command -v kind >/dev/null 2>&1 && echo "  kind: $$(kind version)" || echo "  kind: NOT FOUND (install: brew install kind)"
	@command -v kubectl >/dev/null 2>&1 && echo "  kubectl: $$(kubectl version --client 2>/dev/null | head -1)" || echo "  kubectl: NOT FOUND (install: brew install kubectl)"
	@command -v helm >/dev/null 2>&1 && echo "  helm: $$(helm version --short)" || echo "  helm: NOT FOUND (install: brew install helm)"
	@command -v java >/dev/null 2>&1 && echo "  java: $$(java -version 2>&1 | head -1)" || echo "  java: NOT FOUND (run: make setup-env)"
	@command -v sdk >/dev/null 2>&1 && echo "  sdkman: installed" || echo "  sdkman: NOT FOUND (install: curl -s \"https://get.sdkman.io\" | bash)"
	@echo "  gradle: managed by wrapper (no install needed)"
	@echo "--- Done ---"

up: ## Full stack: create cluster + deploy Microcks
	@$(GRADLEW) up

down: ## Destroy the KIND cluster
	@$(GRADLEW) down

import: ## Import API specs into Microcks
	@$(GRADLEW) importSpecs

status: ## Show cluster and pod status
	@$(GRADLEW) status

load-test: ## Run all Gatling load test simulations
	@$(GRADLEW) :loadtest:gatlingRun

load-test-payment: ## Run only the Payment Gateway load test
	@$(GRADLEW) :loadtest:gatlingRun --simulation mockload.PaymentGatewaySimulation

clean: ## Uninstall Microcks but keep the cluster
	@$(GRADLEW) clean

validate-specs: ## Validate OpenAPI specs
	@$(GRADLEW) validateSpecs
```

### 6. `.sdkmanrc`

Create `.sdkmanrc` at the project root:

```
java=25-open
```

This allows `sdk env install` (or `make setup-env`) to install the right Java version
automatically. SDKMAN! reads this file and installs/activates Java 25.

## Acceptance Criteria

- [ ] All directories exist: `kind/`, `helm/`, `specs/`, `scripts/`, `loadtest/`, `docs/`
- [ ] `build.gradle` exists at project root with all task definitions
- [ ] `settings.gradle` exists at project root
- [ ] `gradlew` and `gradlew.bat` exist and are executable
- [ ] `./gradlew help` prints all available tasks
- [ ] `./gradlew check` runs and reports tool availability
- [ ] `Makefile` exists with `setup-env` and `check` as native targets, rest delegates to `./gradlew`
- [ ] `make setup-env` installs Java via SDKMAN! (or prints install instructions if SDKMAN! missing)
- [ ] `make check` reports tool availability without requiring Java
- [ ] `make help` shows organized target list
- [ ] `.sdkmanrc` exists with `java=25-open`

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/00-project-scaffold.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- AGENTS.md (project overview)

Task: Create the project scaffold per the Deliverables section.

Steps:
1. Create directories: kind/, helm/, specs/, scripts/, loadtest/, docs/
2. Add .gitkeep files to empty directories so Git tracks them.
3. Create build.gradle at the project root with all Exec task definitions.
4. Create settings.gradle with rootProject.name and includeBuild for loadtest.
5. Generate the Gradle wrapper: gradle wrapper --gradle-version 8.12
6. Create the Makefile with native setup-env/check targets and Gradle delegation.
7. Create .sdkmanrc with java=25-open.
8. Verify: ./gradlew help lists all tasks.
9. Verify: ./gradlew check reports tool availability.
10. Verify: make help produces equivalent output.

Key rules:
- build.gradle uses Groovy DSL (not Kotlin DSL).
- No Java/application plugins on the root build — it's orchestration only.
- Exec tasks call scripts in scripts/ — the scripts don't exist yet, that's fine.
- Makefile has two native targets (setup-env, check) that don't need Java.
- All other Makefile targets delegate to ./gradlew.
- The Gradle wrapper lives at the project root, NOT in loadtest/.
- .sdkmanrc targets java=25-open (not 21).
```

# Task 07: Teardown + Makefile Wiring

## Context

This task creates the teardown script and finalizes the Makefile and root `build.gradle` to
wire everything together. After this task, the entire lifecycle can be driven from either
`make` commands or `./gradlew` commands interchangeably.

**Architecture reminder:** Gradle is the primary task engine. The Makefile is a thin convenience
layer that delegates to `./gradlew`. All task logic and dependencies live in `build.gradle`.

## Prerequisites
- Task 00 complete (root Gradle build + wrapper + Makefile skeleton exist)
- Task 01 complete (`scripts/setup-cluster.sh` exists)
- Task 02 complete (`scripts/install-microcks.sh` exists)
- Task 03 complete (OpenAPI specs exist, `validateSpecs` task may need wiring)
- Task 04 complete (`scripts/import-specs.sh` exists)
- Task 05 complete (`loadtest/` Gradle subproject exists)
- Task 06 complete (`docs/` documentation exists)

## Key Files
- `build.gradle` (root) — Current skeleton from Task 00 (may need adjustments)
- `Makefile` — Current thin wrapper from Task 00 (may need adjustments)
- `.cursor/rules/00-project-standards.mdc` — Project standards
- `.cursor/rules/10-infra.mdc` — Script patterns, cluster name
- `scripts/setup-cluster.sh` — Cluster setup (Task 01)
- `scripts/install-microcks.sh` — Microcks install (Task 02)
- `scripts/import-specs.sh` — Spec import (Task 04)

## Deliverables

### 1. `scripts/teardown.sh`

Bash script that:

1. Deletes the KIND cluster:
   ```bash
   kind delete cluster --name microcks-poc
   ```
2. Prints confirmation message.
3. Is idempotent (doesn't fail if the cluster doesn't exist).

Script standards:
- `#!/usr/bin/env bash` + `set -euo pipefail`
- Check if cluster exists before deleting.

### 2. Verify and finalize `build.gradle`

The root `build.gradle` from Task 00 should already have all the Exec tasks defined. Review
and ensure:

- `setupCluster` calls `scripts/setup-cluster.sh` (exists from Task 01).
- `installMicrocks` calls `scripts/install-microcks.sh` and depends on `setupCluster` (Task 02).
- `up` depends on `installMicrocks` (which transitively depends on `setupCluster`).
- `down` calls `scripts/teardown.sh` (created in this task).
- `importSpecs` calls `scripts/import-specs.sh` (Task 04).
- `validateSpecs` exists (created or updated in Task 03).
- `status` shows cluster info and access URLs.
- `clean` runs `helm uninstall` and namespace delete.
- `check` verifies tool availability.
- `help` (default) lists all tasks.

If Task 00's skeleton needs adjustments based on what the other tasks actually created, make
those adjustments here. This is the integration task.

### 3. Verify and finalize `Makefile`

The Makefile from Task 00 should already delegate to `./gradlew`. Verify all targets work:

```makefile
# Thin Makefile — delegates everything to Gradle.
# Use `make <target>` or `./gradlew <target>` interchangeably.

.DEFAULT_GOAL := help

GRADLEW := ./gradlew --console=plain -q

.PHONY: help check up down import status load-test load-test-payment clean validate-specs

help: ## Show available tasks
	@$(GRADLEW) help

check: ## Verify all required tools are installed
	@$(GRADLEW) check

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

### 4. End-to-end verification

After creating the teardown script and finalizing the build files, verify the full lifecycle
works end-to-end:

1. `./gradlew check` — reports tool availability
2. `./gradlew up` — creates cluster + deploys Microcks
3. `./gradlew status` — shows running pods and access URLs
4. `./gradlew importSpecs` — imports specs into Microcks
5. `./gradlew validateSpecs` — validates the OpenAPI specs
6. `./gradlew :loadtest:gatlingRun` — runs load tests (if Microcks is up)
7. `./gradlew clean` — uninstalls Microcks, keeps cluster
8. `./gradlew down` — destroys the cluster

And equivalently via Make: `make up`, `make status`, `make import`, etc.

## Acceptance Criteria

- [ ] `scripts/teardown.sh` exists and is executable
- [ ] Running `scripts/teardown.sh` deletes the KIND cluster
- [ ] Running teardown on a non-existent cluster doesn't error
- [ ] `./gradlew help` lists all lifecycle tasks
- [ ] `./gradlew check` reports tool availability
- [ ] `./gradlew up` chains setupCluster → installMicrocks
- [ ] `./gradlew down` runs teardown.sh
- [ ] `./gradlew importSpecs` runs import-specs.sh
- [ ] `./gradlew status` shows cluster info and access URLs
- [ ] `./gradlew :loadtest:gatlingRun` runs Gatling simulations
- [ ] `./gradlew validateSpecs` validates OpenAPI specs
- [ ] `./gradlew clean` uninstalls Microcks but keeps the cluster
- [ ] All `make` targets delegate correctly to `./gradlew` equivalents
- [ ] `make help` and `./gradlew help` produce equivalent output

## Prompt (for Builder sub-agent)

```
Read the following files for context:
- docs/tasks/07-teardown-makefile.md (this task definition)
- .cursor/rules/00-project-standards.mdc
- .cursor/rules/10-infra.mdc
- build.gradle (root — review and finalize)
- Makefile (review and finalize)
- scripts/setup-cluster.sh (verify it exists)
- scripts/install-microcks.sh (verify it exists)
- scripts/import-specs.sh (verify it exists)

Task: Create the teardown script and finalize the build integration per the Deliverables.

Steps:
1. Create scripts/teardown.sh with idempotent KIND cluster deletion.
2. Make it executable: chmod +x scripts/teardown.sh
3. Review build.gradle — ensure all Exec tasks point to the correct scripts.
4. Review Makefile — ensure all targets delegate to the correct ./gradlew tasks.
5. Fix any mismatches between what Tasks 01-06 actually created and what the build expects.
6. Verify: ./gradlew help lists all tasks.
7. Verify: ./gradlew check reports tools.
8. Verify: make help produces equivalent output.

Key rules:
- The teardown script must not fail if the cluster doesn't exist.
- build.gradle is the source of truth for all task logic.
- Makefile is a thin wrapper — no logic, just delegates to ./gradlew.
- This is the integration task — fix any gaps from earlier tasks.
```

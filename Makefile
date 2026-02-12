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

.PHONY: help setup-env check up down import status load-test load-test-payment clean validate-specs e2e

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
	@echo "    make e2e               End-to-end validation"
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

e2e: ## End-to-end validation of the full stack
	@$(GRADLEW) e2e

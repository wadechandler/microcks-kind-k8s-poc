# Task Index

This directory contains self-contained task definitions for building the Microcks KIND POC.
Each task has enough embedded context for an independent Cursor session or sub-agent to execute
it without needing the full conversation history.

## How to Use

1. **Read the task file** — each contains context, prerequisites, deliverables, and acceptance criteria.
2. **Use the prompt** — at the bottom of each task is a ready-to-use prompt. Copy it into a new
   Cursor chat or use it with a sub-agent.
3. **Follow the order** — tasks have dependencies. Check prerequisites before starting.
4. **Verify before moving on** — each task has acceptance criteria. Don't proceed until met.

## Task Lifecycle

Each task can involve up to 4 roles (run as separate sub-agents or in sequence):

- **Builder** — Implements the task deliverables.
- **Reviewer** — Reads the output, checks against acceptance criteria, flags issues.
- **Validator** — Runs the verification steps, captures evidence (logs, outputs).
- **Debugger** — If validation fails, diagnoses and fixes issues, then re-validates.

For simple tasks, one agent can do all roles. For complex infra tasks, splitting helps.

## Task Order

| #  | Task | Status | Dependencies | Parallelizable |
|----|------|--------|--------------|----------------|
| 00 | [Project scaffold](00-project-scaffold.md) | Done | None | -- |
| 01 | [KIND cluster config + setup](01-kind-cluster.md) | Done | Task 00 | With Task 03 |
| 02 | [Microcks Helm install](02-microcks-helm.md) | Done | Task 01 | -- |
| 03 | [Sample OpenAPI specs](03-sample-specs.md) | Done | Task 00 | With Task 01 |
| 04 | [Import specs script](04-import-specs.md) | Done | Tasks 02, 03 | -- |
| 05 | [Gatling load test project](05-gatling-loadtest.md) | Done | Task 00 | With Tasks 01-04 |
| 06 | [Team documentation](06-team-docs.md) | Done | Task 00 | With Tasks 01-05 |
| 07 | [Teardown + Makefile wiring](07-teardown-makefile.md) | Done | Tasks 01-06 | -- |
| 08 | [README.md finalization](08-readme-finalize.md) | Done | Task 07 | -- |

## Agent Parallelism

```
Phase A (parallel):  Task 01 + Task 03 + Task 05 + Task 06
Phase B (sequential): Task 02 (needs 01)
Phase C (sequential): Task 04 (needs 02 + 03)
Phase D (sequential): Task 07 (needs all above)
Phase E (sequential): Task 08 (needs 07)

Task 00 is the prerequisite for everything — do it first.
```

## Key Files for Context

Any sub-agent starting a task should read these files first:
- `.cursor/rules/00-project-standards.mdc` — Tech stack, project structure, naming conventions
- `.cursor/rules/10-infra.mdc` — Infrastructure patterns (for infra/script tasks)
- `.cursor/rules/20-loadtest.mdc` — Gatling/Gradle patterns (for load test tasks)
- `AGENTS.md` — Full project architecture and decisions

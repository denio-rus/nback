# Development Workflow

This document defines the default workflow for investigating, planning, and implementing changes in Mind at Play. It is intended for all contributors and coding agents, independent of the agent platform.

## 1. Understand the Task

Before changing code:

- Read the GitHub issue or task description and its acceptance criteria.
- Identify the behavior or defect the task is intended to address.
- Check relevant accepted architecture decisions and product documentation.
- Inspect the current implementation and tests. Do not assume that a roadmap, issue, or historical work log accurately describes the current repository state.
- Identify dependencies and boundaries that may be affected by the change.

If the task is ambiguous in a way that affects product behavior, stored data, contracts, or acceptance criteria, ask the project owner before making that decision. Do not silently expand the task.

## 2. Plan the Work

- Use the appropriate installed planning and implementation skills when the task calls for them. Follow their actual instructions rather than relying on remembered workflows.
- For substantial work, prepare a concise implementation plan based on the current code, with small steps, acceptance criteria, and verification commands.
- Keep plans proportional to the task. A small, well-defined change does not need a large planning artifact.
- Work through plan stages one at a time. When the task or plan requires stage-by-stage approval, ask the project owner before starting the next stage.
- Do not begin a later phase merely because its work is visible or convenient.

## 3. Read Only Relevant Context

Start with `AGENTS.md` and follow the links relevant to the task.

- Read the source files, tests, architecture decisions, and product documentation that directly inform the change.
- Follow references when a contract or dependency requires more context.
- Avoid loading all documentation, all game implementations, or archived planning records by default.
- Consult `docs/archive/` only when a specific historical detail is relevant.
- Verify current call sites and behavior before relying on documentation examples; implementation may have changed.

### Architecture Documentation

Read architecture documentation according to the scope of the task; do not load both documents automatically.

- Read `docs/architecture/overview.md` when you need to understand the application's overall structure, major boundaries, or where a feature belongs.
- Read the relevant sections of `docs/architecture/components.md` when you need details about a component's responsibilities, interfaces, dependencies, or interactions.
- For changes that cross component boundaries, use the overview to understand the system and the components reference to inspect the affected interactions.
- For a local bug or small change inside a well-understood component, start with the implementation and tests. Consult architecture documentation only if the investigation reveals a need.
- For a new substantial feature or a change to component responsibilities or shared contracts, consult both documents as relevant, along with the applicable ADRs.

The goal is sufficient context to make a correct change, not exhaustive reading.

## 4. Creating or Extending a Game

When adding a new game or substantially changing an existing game's mechanics, **read and follow `.cline/skills/game-creator/SKILL.md` before planning the implementation or changing game files**.

The `game-creator` skill is the project-specific procedure for game work. It covers the existing Rails game generator, strategy contract, browser implementation, localization, analytics boundaries, and game tests.

- Use the existing Rails game generator and strategy contract. Do not invent a parallel game workflow or framework.
- Read the relevant architecture decisions, especially the analytics data contract, and inspect a close existing game implementation.
- Agree on material gameplay rules and metric semantics before implementing them. Do not invent psychometric rules or silently choose unspecified metrics.
- Keep game-specific payloads, validation, scoring, and metric meaning in the game's strategy. Preserve the shared server-side contracts.
- Follow the skill's verification and completion checklist.

For unrelated tasks, do not load the game-creator skill.

## 5. Implement Within the Existing Architecture

- Prefer established Rails conventions and existing project patterns.
- Keep responsibilities at their owning boundaries and preserve accepted architecture decisions.
- Make the smallest coherent change that satisfies the acceptance criteria.
- Do not introduce a new abstraction, dependency, framework, or generalized mechanism for a single local use case without a concrete need.
- Do not refactor neighboring code merely because it could be improved. Separate necessary shared fixes from unrelated cleanup.
- Keep technical documentation, plans, and code comments in English. Keep user-facing UI localized according to the existing locale conventions.

## 6. Verify the Change

Follow `docs/development/test-strategy.md` for testing principles, TDD, test selection, and verification commands.

- Add or update tests for the behavior and important boundary cases.
- Run focused checks first, then the relevant broader suites and static checks.
- Verify the actual output of each command. Do not report a check as passing unless it completed successfully.
- If an unrelated existing failure appears, report it and do not fix it without the project owner's approval.
- Review the final diff for scope, accidental changes, weakened tests, debug code, and stale documentation.

State clearly which checks were run and which were not.

## 7. Keep Scope and Ownership Clear

- Do not change unrelated files or include unrelated working-tree changes.
- Do not make product, architecture, or data-contract decisions that require owner approval.
- Ask before moving to the next plan stage when approval is required.
- Follow `docs/development/git-workflow.md` for branch, staging, and commit rules. A commit requires the project owner's explicit authorization.

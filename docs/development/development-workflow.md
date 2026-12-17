# Development Workflow

This document defines the default workflow for investigating, planning, implementing, and reviewing changes in Mind at Play. It is intended for all contributors and coding agents, independent of the agent platform.

## 1. Understand the Task

Before changing code:

- Read the GitHub issue or task description and its acceptance criteria.
- Identify the behavior or defect the task is intended to address.
- Check whether the task belongs to a current roadmap phase and whether that phase has a plan.
- Identify dependencies and boundaries that may be affected by the change.

If the task is ambiguous in a way that affects product behavior, stored data, contracts, or acceptance criteria, ask the project owner before making that decision. Do not silently expand the task.

## 2. Investigate Relevant Context

Start with `AGENTS.md` and follow the links relevant to the task.

- Inspect the current implementation and tests. Do not assume that a roadmap, issue, or historical work log accurately describes the current repository state.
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

## 3. Plan the Work

Planning happens at two levels:

- The roadmap defines phases and intended outcomes. A phase plan breaks a phase into tasks and establishes their scope, dependencies, and order.
- For a task already sufficiently defined by its issue and phase plan, do not create a duplicate task plan.
- For a small, well-defined task, a brief sequence of actions is enough.
- For substantial, uncertain, or multi-component work, prepare a concise implementation plan based on the current code, with small steps and verification criteria. It should complement, not repeat, the phase plan, and need not be a separate file.
- If investigation reveals new dependencies or work outside the task's scope, propose updating the phase plan or creating a separate task before expanding the work.

Use the appropriate installed planning and implementation skills when the task calls for them. Follow their actual instructions rather than relying on remembered workflows. When the task or plan requires stage-by-stage approval, ask the project owner before starting the next stage. Do not begin a later phase merely because its work is visible or convenient.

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

## 6. Verify and Review Documentation

Follow `docs/development/test-strategy.md` for testing principles, TDD, test selection, and verification commands.

- Add or update tests for the behavior and important boundary cases.
- Run focused tests first. Add adjacent tests only when the change crosses a boundary or affects a shared contract.
- Do not run the full Rails suite, full JavaScript suite, or full system suite by default. CI owns exhaustive verification; the project owner may run full local checks and provide the output.
- Avoid background polling loops for long-running commands. Use one foreground run where possible; diagnose a failure before rerunning.
- Verify the actual exit status. Do not report a check as passing unless it completed successfully.
- If an unrelated existing failure appears, report it and do not fix it without the project owner's approval.
- Review the final diff for scope, accidental changes, weakened tests, and debug code.
- Report focused checks completed and full checks deferred to CI or owner acceptance.

After implementation, assess whether the change makes any existing documentation inaccurate. This is a relevance check, not a requirement to reread architecture documents for every task.

- If the task did not affect documented architecture facts, no architecture documentation update is needed.
- If component responsibilities, interfaces, dependencies, or interactions changed, update the relevant sections of `components.md`.
- If the overall system structure or major boundaries changed, update `overview.md`.
- If an accepted architectural decision changes, record a new ADR; do not rewrite the historical decision.
- When checking or updating architecture documentation, read only the sections relevant to the change.

State clearly which checks were run and which were not.

## 7. Review Is an Independent Responsibility

Every proposed code change must receive one independent review before it is accepted.

- The developer is responsible for understanding and following the existing architecture while implementing the change.
- The reviewer is independently responsible for verifying that the actual implementation conforms to the applicable architecture, ADRs, and component contracts. This is a required part of review, not an optional quality check.
- The reviewer must follow `docs/development/code-review.md`. Read it at the start of the review, not during unrelated implementation work.
- Passing tests do not establish architectural correctness. A change that contradicts an accepted architectural decision or contract must not be approved even if its tests pass.
- Do not treat the developer's summary or claimed ADR compliance as proof. Verify the relevant behavior in the diff and current code.
- If a change appears to require departing from an accepted ADR, stop and request an explicit architecture decision before approving the implementation. Do not approve a local workaround as a substitute.

The reviewer should report findings with actionable evidence and distinguish blocking issues from non-blocking suggestions. After fixes, the reviewer performs a targeted follow-up on the findings and affected code, not another full review by default. CI is the default owner of full-suite verification; review should inspect its results rather than rerun all checks. The project owner retains final decision authority.

## 8. Keep Scope and Ownership Clear

- Do not change unrelated files or include unrelated working-tree changes.
- Do not make product, architecture, or data-contract decisions that require owner approval.
- Ask before moving to the next plan stage when approval is required.
- Follow `docs/development/git-workflow.md` for branch, staging, and commit rules. Agents are authorized to create scoped commits as part of assigned implementation tasks; no separate approval is required.

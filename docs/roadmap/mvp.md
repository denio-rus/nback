# MVP Roadmap

## Purpose

This roadmap describes the remaining work required to release the first usable MVP of Mind at Play.

It is a high-level coordination document, not an implementation plan. Do not execute the entire roadmap as one task. Before each phase, inspect the current repository state and create a phase-specific implementation plan using the installed Superpowers workflow and the project's custom agent instructions.

## Current baseline

The original MVP implementation plan is `docs/superpowers/plans/2026-11-22-mind-at-play-mvp.md`. Its work log is `docs/superpowers/plans/work_log.md`.

The work log records implementation of the main application foundation, games, Check-in, Insights, account flows, feedback, About, articles, and administration. Treat this as historical evidence, not proof that every item is still correct or complete. Verify the current code and tests before relying on it.

The following accepted architecture decisions govern remaining work:

- ADR 0001 — Analytics Data Contract.
- ADR 0002 — User-configurable Input Methods.
- ADR 0003 — Game Submission Contract.

The following game work items are currently tracked separately:

- [Issue #19 — Reaction Time protocol and metrics](https://github.com/denio-rus/nback/issues/19)
- [Issue #20 — Stroop protocol and metrics](https://github.com/denio-rus/nback/issues/20)
- [Issue #21 — N-back protocol and metrics](https://github.com/denio-rus/nback/issues/21)
- [Issue #22 — Adaptive Reaction Test phase results](https://github.com/denio-rus/nback/issues/22)

## Phases

### Phase 0. Reconcile the existing implementation with the current decisions

Inspect the current repository, the original implementation plan, its work log, the accepted ADRs, and open GitHub issues.

- Identify which original plan items are already implemented, incomplete, obsolete, or superseded by later decisions.
- Identify any conflicts between the original plan and ADRs 0001–0003.
- Do not redo completed work.
- Do not rewrite the original plan or work log merely to make them match this roadmap.
- Record only concrete remaining gaps that affect the MVP.

**Exit criteria:** There is a reviewed list of remaining work, with completed work excluded and dependencies made explicit.

### Phase 1. Complete game protocols and result metrics

Implement the agreed scope of Issues #19–22.

- Preserve each issue's protocol, metrics, and acceptance criteria.
- Keep validation and authoritative result calculation on the server.
- Add or update tests for sequence generation, trial validation, scoring, edge cases, and result shape as applicable.
- Update strategy versions and relevant documentation when required.
- Do not add unrelated metrics, tests, or game features.

Work through the issues one at a time unless the project owner explicitly approves parallel work. Follow the project's rule to obtain approval before starting a new phase.

**Exit criteria:** All four issues are implemented and verified; each game produces the agreed server-calculated results.

### Phase 2. Complete the server-side result contracts

Verify and implement the complete data flow required by ADRs 0001 and 0003:

Browser submission → common session envelope with game-specific payload → server-side validation → game strategy scoring → normalized analytics results.

- Keep browser submission payloads specific to each game.
- Do not trust client-calculated metrics.
- Keep game-specific validation and metric semantics inside the corresponding strategy.
- Expose normalized `points` and `series` to consumers according to ADR 0001.
- Keep Insights independent of raw game submission formats.
- Add contract and integration tests at the appropriate boundaries.

Do not introduce extra generic abstractions or versioning mechanisms unless the inspected implementation demonstrates a concrete requirement.

**Exit criteria:** Every supported game follows the submission flow and exposes validated, normalized analytics results through the agreed contract.

### Phase 3. Align Check-in and Insights with the normalized results

Check the existing Check-in and Insights implementation against the current product design and accepted analytics contract.

- Preserve the existing lightweight Check-in concept; do not turn it into a larger questionnaire.
- Ensure a game session can be associated with an optional Check-in as intended by the product design.
- Update Insights to consume normalized results rather than legacy game-specific result fields.
- Present the agreed metrics with clear names, units, denominators, and phase information where applicable.
- Preserve personal history and descriptive presentation.
- Do not add diagnostic conclusions, normative thresholds, cross-user comparisons, or combined scores.
- Handle missing or insufficient measurements without inventing values.

**Exit criteria:** A user can record an optional Check-in, complete supported tests, and review their results and history through the normalized analytics contract.

### Phase 4. Release readiness

Review the complete application as a deployable MVP.

- Verify the main user journeys end to end: registration and confirmation, sign-in, optional Check-in, game execution, result submission, Insights, and account deletion.
- Verify email delivery in production; the original design document records production SMTP as not configured.
- Review security checks, dependency vulnerabilities, authorization, privacy-sensitive data handling, and deletion behavior.
- Verify production configuration, recurring jobs, database setup, and deployment instructions.
- Run the relevant automated test suites, JavaScript tests, system/browser tests, and static checks.
- Smoke-test supported desktop and mobile layouts.
- Fix release-blocking defects. Record non-blocking issues separately instead of expanding MVP scope.

**Exit criteria:** The application is deployable, production-critical configuration is in place, and the core user journeys pass verification.

## Agent execution rules

For every phase:

1. Read `AGENTS.md`, applicable Cline rules, relevant project skills, and the installed Superpowers skill instructions before planning or implementation.
2. Inspect the current branch, working tree, relevant code, tests, documentation, and GitHub issue state. Never assume this roadmap is a description of the current code.
3. Use Superpowers for the appropriate workflow (investigation, design, implementation planning, execution, and review). Follow the actual installed skill instructions rather than relying on remembered skill names or behavior.
4. Create a separate implementation plan for the phase before changing application code. Keep the plan specific to the current repository state.
5. Break work into small tasks with explicit acceptance criteria and verification commands.
6. Follow TDD where applicable and the project's test execution instructions.
7. Keep each change within the approved scope. Do not fix unrelated failures or include unrelated working-tree changes.
8. Do not commit unless the project owner explicitly asks for a commit or has delegated committing.
9. Complete one phase at a time and wait for the project owner's approval before starting the next phase.

## MVP scope boundaries

The MVP remains a personal self-observation application.

Do not add social features, leaderboards, cross-user comparisons, medical recommendations, diagnostic interpretations, normative scores, or features that are not required by the phases above.

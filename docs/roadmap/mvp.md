# MVP Roadmap

## Purpose

This roadmap describes the remaining work required to release the first usable MVP of Mind at Play.

It is a high-level coordination document, not an implementation plan. Do not execute the entire roadmap as one task. Before each phase, inspect the current repository state and create a phase-specific implementation plan. Follow [the development workflow](../development/development-workflow.md) for general task, planning, and execution rules.

## Current baseline

The core game protocols and result metrics have been implemented and merged:

- [Reaction Time — PR #36](https://github.com/denio-rus/nback/pull/36)
- [Stroop — PR #38](https://github.com/denio-rus/nback/pull/38)
- [N-back — PR #39](https://github.com/denio-rus/nback/pull/39)
- [Adaptive Reaction Test — PR #40](https://github.com/denio-rus/nback/pull/40)

The Tailwind update (PR #37) and independent architecture review procedure (PR #31) are also merged.

The following accepted architecture decisions govern remaining work:

- ADR 0001 — Analytics Data Contract.
- ADR 0002 — User-configurable Input Methods.
- ADR 0003 — Game Submission Contract.

Do not reopen completed game work or add new games and metrics as part of the remaining MVP work unless the project owner explicitly changes the scope.

## Phases

### Phase 1. Display authoritative server-calculated game results

Complete the result presentation part of [Issue #34 — Avoid persistent storage of anonymous game sessions](https://github.com/denio-rus/nback/issues/34) as a separate change, before changing anonymous session storage.

- Inspect the existing result submission response and define the result data each game needs to display.
- Make the shared client submission helper return the parsed server response to game controllers.
- Update all supported games to display results calculated by their server-side strategies, not locally maintained counters or client-derived outcomes.
- Show game-specific breakdowns where the server contract provides them, including relevant conditions or phases.
- On submission or response failure, show an explicit failure state; do not present local counters as authoritative final results.
- Add JavaScript and system/integration tests proving that displayed results come from the server response and that failures are handled.
- Keep this change limited to result delivery and presentation. Do not change session creation, persistence, game protocols, strategy calculations, or analytics storage contracts.

**Exit criteria:** All supported games display their authoritative server-calculated results after the single final submission, and do not misrepresent local counters as saved or verified results.

### Phase 2. Stop persisting anonymous game sessions

Complete the anonymous-session part of [Issue #34](https://github.com/denio-rus/nback/issues/34) in a separate change, after Phase 1.

- Replace persisted anonymous GameSession records with a signed, expiring token that carries the game setup needed to validate and score the final submission.
- Generate the complete game setup before play, as required by the existing game lifecycle. Do not introduce HTTP requests during gameplay.
- Add a dedicated anonymous result-submission path that verifies the token and reuses the existing server-side strategy validation and scoring.
- Return the same result contract used for registered game sessions so the result presentation from Phase 1 works unchanged.
- Do not persist anonymous sessions, results, durable visitor identifiers, cookies, or browser-based personal history.
- Keep registered users' session persistence and history unaffected.
- Clearly tell visitors that anonymous results are available for the current play-through only and are not saved for future visits.
- Test successful play, token tampering, expiry, wrong-game tokens, invalid submissions, absence of anonymous database writes, and unchanged registered-user behavior.

**Exit criteria:** An unregistered visitor can complete a game and view its server-calculated result without creating a persistent session or storing personal data. Registered users retain the existing saved-session behavior.

### Phase 3. Verify analytics integration and finish Check-in / Insights

Verify the actual end-to-end flow against ADRs 0001 and 0003:

Browser submission → server-side validation → game strategy scoring → normalized points / series → result presentation and Insights.

- Check all supported games against the normalized analytics contract. Do not change working game protocols or add metrics without a concrete requirement.
- Ensure Insights consumes normalized results rather than legacy game-specific result fields.
- Present metrics with clear names, units, denominators, and phase information where applicable.
- Handle missing or insufficient measurements without inventing values.
- Preserve the lightweight, optional Check-in; it must not block or complicate playing a game.
- Verify that registered users' sessions can be associated with Check-ins and appear in personal history and trends as intended.
- Keep the presentation descriptive: no diagnostic conclusions, normative thresholds, cross-user comparisons, or combined scores.

**Exit criteria:** A registered user can optionally record a Check-in, complete supported games, and review their individual results and personal trends through the normalized analytics contract.

### Phase 4. Release readiness

Review the complete application as a deployable MVP.

- Verify the main user journeys end to end: registration and confirmation, sign-in, password recovery, optional Check-in, anonymous and registered game play, result submission, Insights, and account deletion.
- Verify that anonymous results are not retained for future visits and that account deletion removes the user's associated data as intended.
- Verify production email delivery and configure SMTP if required.
- Review security checks, dependency vulnerabilities, authorization, privacy-sensitive data handling, and deletion behavior.
- Verify production configuration, recurring jobs, database setup, and deployment instructions.
- Run automated tests, JavaScript tests, system/browser tests, and static checks.
- Smoke-test supported desktop and mobile layouts.
- Fix release-blocking defects. Record non-blocking issues separately instead of expanding MVP scope.

**Exit criteria:** The application is deployable, production-critical configuration is in place, and the core user journeys pass verification.

## Non-blocking maintenance

### Issue #13 — Remove the temporary Capybara workaround

[Issue #13](https://github.com/denio-rus/nback/issues/13) tracks the workaround for Chrome 158 rejecting the wildcard origin in Capybara's browser reset.

The upstream fix was merged into Capybara on 2026-12-02 ([upstream PR #2868](https://github.com/teamcapybara/capybara/pull/2868)), but it is not present in the released dependency currently used by this project: both the upstream repository and this project's lockfile still report Capybara 3.40.0.

Keep the local workaround for now. When a released Capybara version includes the upstream fix:

- Upgrade the dependency.
- Remove the local monkey patch and its temporary comments.
- Run system tests in CI with Chrome 158 or newer and confirm reset/teardown work without the workaround.
- Close Issue #13 only after that verification succeeds.

This is tracked maintenance, not a separate MVP phase. The issue does not block MVP release while the workaround remains in place and the system tests pass.

## MVP scope boundaries

The MVP remains a personal self-observation application.

Do not add social features, leaderboards, cross-user comparisons, medical recommendations, diagnostic interpretations, normative scores, new games, or features that are not required by the phases above.

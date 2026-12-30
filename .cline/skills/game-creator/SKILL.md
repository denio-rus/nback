---
name: game-creator
description: Create or extend a game in the mind_at_play Rails application using its existing Rails game generator, strategy contract, Stimulus conventions, localization, and test workflow. Use when adding a new game or substantially changing an existing game's mechanics.
---

# Game Creator

Follow this project-specific workflow when creating a game. Reuse the existing game infrastructure; do not design a new framework.

## 1. Inspect before changing

Read the generator and its templates first:

- lib/generators/game/game_generator.rb
- lib/generators/game/templates/
- test/generators/game_generator_test.rb

Then inspect the closest existing implementation. Choose examples by mechanics, not just by file name:

- app/models/games/base_strategy.rb — required strategy contract and shared result handling.
- app/models/games/<example>_strategy.rb — server-side setup, validation, scoring, and metrics.
- app/javascript/controllers/games/base.js — shared browser helpers.
- app/javascript/controllers/games/<example>_controller.js — Stimulus lifecycle and interaction conventions.
- app/views/games/_<example>.html.erb — game markup and Stimulus values.
- config/locales/games/<example>.<locale>.yml — translations for every supported locale.
- test/models/games/<example>_strategy_test.rb, test/system/<example>_game_test.rb, and relevant JavaScript tests.

Start with AGENTS.md and follow the relevant links in the development workflow. Read the applicable architecture decisions, especially:

- docs/architecture/decisions/0001-analytics-data-contract.md — normalized server results consumed by Insights.
- docs/architecture/decisions/0003-game-submission-contract.md — the common browser submission envelope and game-specific payload boundary.

Inspect current call sites before relying on any API described in documentation.

Do not read every game implementation by default. Inspect one close example and another only when it clarifies a different pattern.

## 2. Confirm the game specification

Before running the generator, make sure the requirements define:

- What the player sees and does; the core gameplay loop.
- Stimuli, answer options, timing, trial/round/phase structure, and completion conditions.
- Correct-answer rules, misses, invalid actions, and any adaptive/difficulty rules.
- What is generated at session creation and stored in the session setup.
- What the browser receives from that setup and what it must keep client-side.
- What the browser reports for each trial in the game's own submission payload.
- Which submitted values the server can independently verify or recompute.
- How the game-specific payload fits the common `session_id` + `submission` envelope.
- Primary and optional secondary metrics, their units, and how they are calculated.
- Whether within-session progression or phases are meaningful.
- User-facing title, short description, and instructions.

Ask only about decisions that materially affect the rules, stored data, validation, or metrics. Do not silently invent psychometric rules. If the owner has not specified a metric, explain the options and agree on one before implementation.

Keep the specification concise. It may live in the task description or a project spec if the work needs a durable artifact; do not create a new documentation hierarchy for a small game.

## 3. Generate the standard files

Use the existing generator; do not manually recreate its boilerplate:

    bin/rails generate game <system_name> --category=<category>

- system_name must be lowercase snake_case, starting with a letter and containing only lowercase letters, digits, and underscores.
- category must be one of the current Games::CATEGORIES in app/models/games.rb.
- The generator creates the strategy, game partial, Stimulus controller, strategy test, and English locale file.
- Review every generated file. The templates intentionally contain TODOs and fail-closed result validation; generated code is not a finished game.

Do not edit Games::Registry or db/seeds.rb just to register a game. The registry discovers *_strategy.rb files automatically. Games::Registry.sync! (also run by bin/rails db:seed) creates or updates the corresponding Game record. Verify this behavior rather than adding duplicate registration.

## 4. Implement the server strategy

Implement Games::<Name>Strategy < Games::BaseStrategy in app/models/games/<system_name>_strategy.rb.

Required metadata and hooks are defined by Games::BaseStrategy. At minimum, provide:

- category — an existing category key.
- spec_version — "<system_name>@<integer>"; increment when stored rules/result semantics change incompatibly.
- setup_game — all material needed for one play-through. It is persisted as JSONB, so ensure it round-trips through JSON without relying on Ruby-only types.
- permitted_result_keys and, when needed, extra_trial_keys — explicitly whitelist client-supplied values.
- primary_unit and optional secondary_unit.
- sample_payload(setup) — a representative valid browser payload for the shared contract test.
- validate_result(setup, payload) — implement real, fail-closed validation. Check shape, types, ranges, counts/order, and consistency with the stored setup as appropriate.
- score(setup, payload) — recompute correctness and deterministic counters on the server. Never trust client-supplied correctness or aggregate scores when the server can derive them from setup and answers.
- primary_metric(result) and optional secondary_metric(result).

Use optional hooks such as phases, switch_cost_phases, trial_outcome, and article_slug only when the game needs them. Preserve the shared result handling in BaseStrategy#handle_result; do not override it to bypass the common whitelist, trial limit, validation, or score merge.

The browser sends the common submission envelope (`session_id` plus `submission`); the contents of `submission` remain specific to the game. Keep that payload limited to information the server needs to validate the play-through and calculate results (for example, answers and reaction times). The server validates it against the persisted session setup and owns the authoritative interpretation. Do not send client-calculated aggregate metrics as authoritative data. Record one trial per presented stimulus when omissions matter; represent a miss explicitly and consistently.

Keep game-specific rules and metric meaning in the game's strategy. Do not add game-specific branching to BaseStrategy, the registry, or Insights just to accommodate one game.

## 5. Feedback and progress during a test

Do not reveal performance feedback while a test is in progress. This includes correct/incorrect counts, accuracy, scores, and other indicators that could influence the participant's strategy.

Neutral progress information is allowed when it helps the participant understand how much of the test remains. Choose a representation that follows the test's natural structure, such as stimuli, attempts, intervals, or elapsed time. The exact presentation may differ between tests.

Do not expose information that could help participants predict upcoming stimuli or infer hidden test structure, including a fixed target count.

Show performance results only after the test is completed.

## 5. Implement the browser game

Complete the generated partial and Stimulus controller.

- The partial is rendered by app/views/game_sessions/play.html.erb as games/<system_name>. Its filename and Stimulus controller identifier must match the generated convention.
- Follow the example partial's pattern for passing the Rails-generated submit URL and serialized setup/messages as Stimulus values. Do not construct route URLs in JavaScript.
- Use controllers/games/base helpers where applicable: t, createTimers, and submitResult.
- Initialize controller state in connect(); clean up timers and global event listeners in disconnect().
- Keep the client responsible for presentation and input capture, not authoritative scoring.
- Submit the common envelope using the shared submitResult helper and handle failed, duplicate, and network submissions deliberately. Keep the game-specific payload aligned with the strategy's permitted input and validation rules. Do not show completion as successfully saved before the response confirms it.
- Use existing theme token classes for colors and existing UI conventions. Avoid introducing dependencies or a new client-side framework.

The controller is auto-loaded through Stimulus. Do not add a manual registration entry unless the current loading configuration has changed.

## 6. Localization and game discovery

- The generator creates the English source file at config/locales/games/<system_name>.en.yml.
- Add a translation file at config/locales/games/<system_name>.<locale>.yml for **every locale supported by the application**. The current supported locales are defined in config/locales/languages.yml (currently: en, es, pt, ru, fr, ar, ja, zh, ko, de, it, pl, id). Do not assume that English and Russian are the only required locales.
- Keep translation keys structurally aligned across every locale. English is the source; translate all user-visible strings, including nested UI labels, descriptions, instructions, result labels, and error messages. Preserve interpolation placeholders and machine-readable keys/values.
- Include title, description, and a non-empty ui hash. Add ui.secondary_label when the strategy declares a secondary metric. Translate all text shown by the browser; keep machine-readable keys/values (such as color identifiers) locale-independent.
- The game catalogue and detail page use the localized title/description. Inspect app/views/games/index.html.erb before assuming each game has its own cover: the current catalogue uses a shared image.
- Run Games::Registry.sync! or bin/rails db:seed in the development environment when a database record is needed. Do not modify existing games' active state or data as a side effect.

## 7. Analytics boundaries

Games owns game-specific result structure, validation, scoring, and metric semantics. Insights must not inspect a game's raw result payload or learn game-specific rules.

Follow both contracts, which describe different boundaries:

- docs/architecture/decisions/0003-game-submission-contract.md defines Browser → Server: a common session envelope containing a game-specific submission payload. Do not force different games into one universal payload schema.
- docs/architecture/decisions/0001-analytics-data-contract.md defines Server → Insights: normalized `points` and `series`.

For the normalized analytics contract:

- **points** is the collection of session-level scalar metrics; each individual entry is a **point** with a metric identifier, value, and unit.
- **series** represents a metric as an ordered progression within one session. Each series has a metric identifier and unit.
- **measurements** are the entries within a series. Each measurement has an x-coordinate and value, with optional phase metadata.
- A game may provide both points and series for the same session. They are two representations of metrics, not separate metric categories.
- Do not use **samples** as the contract term for series entries.
- Do not claim that different games' metrics are comparable.
- These are data contracts, not chart types. Do not introduce chart configuration or presentation logic into a game strategy.

These ADRs define accepted boundaries; inspect the current implementation before assuming a complete submission or analytics provider API already exists. Add only the integration required by the task and current code. Do not invent a new universal payload schema or analytics abstraction.
## 8. Tests and verification

Add tests that reflect the game's rules, not just that the page renders.

1. Strategy unit tests in test/models/games/<system_name>_strategy_test.rb:
   - valid sample payload and common submission envelope;
   - correct and incorrect answers, including misses;
   - invalid types/ranges/counts/order and disallowed payload keys;
   - tampered stimulus/phase/setup mismatches and envelope/session mismatches;
   - server-recomputed scores and metrics;
   - relevant phase/trial outcome behavior.
2. Submission and shared contracts:
   - test the HTTP submission envelope and session ownership/association at the request boundary;
   - test/models/games/strategy_contract_test.rb automatically exercises every registered strategy. Ensure the sample game-specific payload produces a valid result for its setup and a numeric primary metric (and secondary metric when declared).
3. System test in test/system/<system_name>_game_test.rb:
   - game can be opened and started;
   - English and Russian UI (the existing system-test coverage);
   - representative real interaction;
   - complete play-through, including omissions where relevant;
   - result is submitted and persisted with expected trial structure and metrics.
4. JavaScript tests in test/javascript/ when game logic can be isolated from the DOM. Follow the existing Node test conventions; run them separately.

Run focused tests first, then the relevant Rails tests, system test, JavaScript tests, and RuboCop for changed Ruby files. Follow the exact execution and timeout guidance in AGENTS.md. Do not claim a test passed unless its completed output confirms it. If an unrelated existing failure appears, report it rather than fixing it within this task.

## 9. Completion checklist

Before declaring the game complete, verify:

- [ ] The generator was used and all generated TODOs were resolved.
- [ ] Strategy metadata, setup, game-specific submission payload whitelist, validation, scoring, and metrics are implemented.
- [ ] Browser submission uses the common session envelope; server validation and result calculation remain authoritative.
- [ ] Client/server responsibilities are respected; server scoring is authoritative.
- [ ] Partial, Stimulus controller, route value, and cleanup work together.
- [ ] Translation files exist for every locale listed in config/locales/languages.yml and their keys are structurally aligned.
- [ ] Registry discovers the strategy and database sync creates the game record.
- [ ] Strategy, system, and applicable JavaScript tests cover the gameplay.
- [ ] Relevant tests and lint checks have completed successfully.
- [ ] No unrelated architecture, dependencies, or abstractions were introduced.

Keep the change scoped to this game. Do not refactor neighboring games or shared infrastructure unless a concrete requirement exposes a shared defect; explain and separate such work when appropriate.

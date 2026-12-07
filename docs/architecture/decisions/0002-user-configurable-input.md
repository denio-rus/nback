# ADR 0002: User-configurable Input Methods

- **Status:** Accepted
- **Date:** 2026-12-07

## Context

Different games may be more convenient with different input methods. Users should be able to choose controls independently for each game and remap keyboard keys where applicable.

Input handling should remain independent of game logic.

## Decision

Each game declares which input methods it supports: keyboard, mouse, and/or touch.

Users can choose an input method independently for each game and remap keyboard keys to game actions.

Game logic operates exclusively on **logical input actions** (e.g. `match`, `red`, `green`), never on physical input events, device types, or key values.

Input adapters translate keyboard, mouse, and touch events into logical actions.

User preferences and key bindings are stored locally in the browser (`localStorage`), separately for each game.

## Analytics

Input method and key bindings are not stored in session results. The application does not enforce identical input conditions or restrict comparisons between sessions.

Users are advised to compare results obtained under similar conditions. Ensuring comparability is their responsibility.

## Consequences

- Input handling is decoupled from game logic.
- Games can support multiple input methods without changing their core logic.
- Input preferences persist between sessions in the same browser.
- No server-side user settings or additional analytics fields are required.

# ADR 0003: Game Submission Contract

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

Games run in the browser and submit session data to the server.

Different games collect different types of data. For example:

- N-back collects responses to presented stimuli.
- Reaction Time collects reaction times, misses, and premature responses.
- Stroop collects responses, reaction times, and stimulus conditions.

These data structures are specific to each game's mechanics. Forcing all games to use a universal submission schema would introduce unnecessary constraints.

At the same time, the application needs a consistent way to receive, validate, and process game submissions.

ADR 0001 defines the normalized analytics contract (`points` and `series`) consumed by Insights. It does not define the format of data submitted by browser games.

## Decision

### 1. Common submission envelope

All games use a common external submission envelope.

The envelope identifies the session and contains a game-specific payload.

Example:

```json
{
  "session_id": "abc123",
  "submission": {
    "responses": [
      { "stimulus_id": 1, "action": "match" },
      { "stimulus_id": 2, "action": null }
    ]
  }
}
```

The example illustrates the envelope structure. The contents of `submission` are defined by the individual game.

### 2. Game-specific submission payloads

Each game defines its own submission schema.

The payload contains the data required by the server to validate the session and calculate its results.

For example:

- N-back submits responses to stimuli.
- Reaction Time submits trial responses and reaction times.
- Stroop submits responses, reaction times, and stimulus conditions.

Games are not required to share a common structure for their internal measurements or responses.

### 3. Server-side validation

The server is responsible for validating submitted data.

Validation must verify that the submission is consistent with the session configuration and the data generated for that session, where applicable.

The server must not trust client-calculated metrics as authoritative results.

Invalid or inconsistent submissions must not produce accepted session results.

### 4. Server-side result calculation

Each game's server-side strategy is responsible for calculating metrics from validated submission data.

The strategy produces normalized analytics results according to ADR 0001.

The processing flow is:

1. Receive the submission.
2. Resolve the game strategy using the session's game identifier.
3. Validate the game-specific payload.
4. Calculate metrics from validated data.
5. Produce normalized analytics results (`points` and `series`).

### 5. Separation of contracts

There are two distinct contracts:

| Direction | Contract |
|---|---|
| Browser → Server | Common envelope with a game-specific submission payload |
| Server → Insights | Normalized analytics contract defined in ADR 0001 |

The browser submission contract must not depend on the internal structure of normalized analytics results.

## Consequences

- All games use a consistent submission mechanism.
- Each game can define a payload that reflects its own mechanics.
- Server-side validation and calculation remain authoritative.
- Insights receives a consistent analytics structure regardless of the originating game.
- New games can introduce their own submission schemas without changing the common analytics contract.
- Changes to a game's submission schema must be coordinated between its browser implementation and server-side strategy.
- The common envelope can be extended independently of individual game payloads.

# Code Review

This document defines the independent review procedure for pull requests. It is intended for reviewers and coding agents, regardless of platform.

## 1. Review Entry Point

Start the review by reading:

1. `AGENTS.md` for repository-wide instructions and links.
2. This document for the review procedure.
3. The GitHub issue or task description and the pull request description.

Then inspect the actual PR diff and identify the behavior, files, components, and contracts affected. Do not assume the PR description fully or accurately describes the implementation.

## 2. Load Only Relevant Architecture Context

Before judging implementation details:

- Identify which component boundaries, interfaces, data flows, and persisted contracts the diff touches.
- Read the applicable ADRs and the relevant parts of `docs/architecture/overview.md` and/or `docs/architecture/components.md`.
- Follow references from those documents only when needed to understand an affected contract or dependency.
- Inspect the current implementation and call sites to confirm that documentation still describes actual behavior.
- Do not read every ADR, the full architecture documentation, unrelated components, or archived documents by default.

For a local change within a well-understood component, the relevant implementation, tests, and any directly applicable ADR may be sufficient. For cross-component changes or changes to shared contracts, broaden the investigation enough to verify the affected interactions end to end.

## 3. Review the Implementation Independently

Verify the change against the issue's acceptance criteria and the repository's existing design. In particular:

- Does the implementation preserve applicable ADRs and established contracts?
- Are responsibilities kept at the correct component boundaries?
- Does the data flow follow the existing lifecycle and interfaces, rather than introducing an unapproved parallel mechanism?
- Are new endpoints, requests, persistence, abstractions, dependencies, or configuration actually necessary and consistent with the design?
- Are edge cases and failure paths handled at the correct boundary?
- Do tests verify the intended behavior and important contracts, or merely encode the implementation's assumptions?
- Has the change weakened, bypassed, or removed relevant tests?
- Are documentation changes accurate and limited to facts affected by this change?

Do not infer compliance from naming, comments, a developer checklist, or passing tests. Trace the relevant behavior through the actual code and tests.

## 4. Architecture Mismatch Is Blocking

A change that contradicts an accepted ADR, shared contract, or established component responsibility is a blocking finding, even when it works functionally and all tests pass.

- Do not approve the PR until the mismatch is resolved.
- If the implementation requires a new architectural decision, ask the project owner to decide before approving it.
- Do not silently reinterpret, bypass, or locally work around an accepted ADR.
- When the implementation is based on a fundamentally incorrect architectural premise, recommend replacing the implementation rather than preserving it at the cost of accumulating workarounds.

The reviewer verifies conformance; the reviewer does not unilaterally change product requirements or accepted architecture.

## 5. Review Scope and Cost

Perform one independent review of the complete PR diff against its acceptance criteria and applicable architecture. Do not repeat the same full review because a test command was rerun or because the author made a small correction.

The reviewer should not rerun the full test suite by default. Inspect the CI results and the implementation agent's verification report. Run a focused check only when the diff or evidence leaves a specific question unresolved. Do not spend review time reproducing unrelated environment failures.

After the author addresses findings, perform a targeted follow-up:
- verify each blocking finding against the changed lines and relevant call sites;
- inspect the surrounding diff for regressions introduced by the fix;
- request another full review only if the implementation changed substantially, the original review missed a material area, or the owner explicitly asks for it.

Do not turn non-blocking suggestions into mandatory revision cycles. The project owner decides whether to accept them or defer them.

## 6. Findings and Review Outcome

Report findings in order of severity. Each finding should include:

- The specific file/behavior involved.
- The violated requirement, ADR, contract, or concrete risk.
- Why the current implementation is incorrect or unsafe.
- A practical direction for resolving it.

Separate blocking findings from non-blocking suggestions. Avoid style-only comments unless they identify a meaningful maintainability problem or violate an established project rule.

A review is not complete until the reviewer has stated:

- Whether any blocking findings remain.
- Which architecture documents or ADRs were checked.
- Which tests or checks were inspected or run, and which were not.

Do not claim to have run checks that were only read in CI or inferred from the PR status.

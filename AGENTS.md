# Agent Instructions

Project: `mind_at_play`, Rails 8.1, Ruby 3.4.4, PostgreSQL.

Technical documentation and implementation plans should be written in English. Code comments should also be in English. Keep user-facing UI localized. Conversations with the project owner may be in Russian.

MVP roadmap: `docs/roadmap/mvp.md`.
Original detailed implementation plan: `docs/superpowers/plans/2026-11-22-mind-at-play-mvp.md`.
Work log for the original implementation: `docs/superpowers/plans/work_log.md`.

The roadmap describes the remaining path to MVP. The original implementation plan and work log describe the initial build; inspect the current repository before treating any historical task as still outstanding.

When creating or extending a game, follow the project skill at `.cline/skills/game-creator/SKILL.md`. Use the existing Rails game generator and strategy contract; do not invent a parallel workflow.

## Test execution

The following timings were measured on the project owner's machine (8 cores): the full `bin/rails test` suite takes about 27 seconds, `bin/rubocop` about 8 seconds, and a single test file about 15–20 seconds. A single tool invocation may time out after 30 seconds. An interrupted command does not provide a reliable result; do not assume it completed.

1. **Run the full test suite in the background and write its output to a log.** Do not run `bin/rails test` directly in a single invocation when it may approach the timeout.

   ```sh
   cd /home/denio/my_prj/self_test/nback && (bin/rails test > /tmp/nback_test.log 2>&1; echo done >> /tmp/nback_test.log) &
   ```

   Then read the log in a separate invocation, for example: `sleep 25; tail -15 /tmp/nback_test.log`. The run is complete when the last line is `done`. The summary should report `N runs, N assertions, 0 failures, 0 errors`. If `done` is not present, read the log again; do not start another test run.

2. **Run RuboCop** on changed paths where practical, for example: `bin/rubocop app config test`. It can also run alongside the test suite in the background, with both outputs written to logs.
3. **Run an individual test file or test directly** when appropriate, using a timeout below the tool limit:
   - File: `timeout 28 bin/rails test test/controllers/admin/feedback_messages_controller_test.rb`
   - Individual test: append `:<line>`, for example `test/models/user_test.rb:42`.
   Use `tail -15` or `grep -E 'runs|Failure|Error'` to inspect concise output.

4. **Do not run the full suite after every change.** Recommended order: add or update the test and confirm it fails; implement the change; run relevant nearby tests; run the full suite once before considering the task complete.
5. **Do not run two Rails test suites simultaneously.** Tests run in parallel using `parallelize(workers: :number_of_processors)` and create databases `mind_at_play_test_0` through `mind_at_play_test_7`. Concurrent runs can interfere with each other.
6. **Inspect concise output.** Full test output can be long. When a test fails, locate `Failure:` or `Error:` and inspect the relevant lines.
7. Tests in `test/system` and JavaScript tests in `test/javascript/` are not included in `bin/rails test`. Run JavaScript tests separately with `node --test test/javascript/*.mjs`.

If a test fails and the task did not modify that test or its relevant behavior, stop and report the failure. Do not fix unrelated failures without approval.

## Git and commit rules

- Keep the task scope and commit scope explicit. A commit should contain one coherent, logically complete change.
- Before staging or committing, inspect `git status` and `git diff` (including untracked files).
- Stage only files and hunks that belong to the current task. Prefer explicit paths or interactive hunk staging; do not use `git add .` or `git add -A` as a shortcut.
- Never include unrelated working-tree changes just because they are present. Leave them untouched.
- If a file contains both task-related and unrelated edits, stage only the relevant hunks. Do not discard, overwrite, or otherwise alter the unrelated edits.
- If the scope of an existing change is unclear, stop and ask the project owner before staging it.
- Do not create a commit unless the project owner explicitly asks for a commit or has explicitly delegated committing as part of the task. Preparing changes and committing them are separate actions.
- Do not require a change from one task to be carried into the next commit. A commit must not serve as a container for leftover changes.
- Update the work log only when the task or project owner calls for it. If a work-log entry is part of the current task, include it in that task's own commit; never defer it automatically to a later, unrelated commit.

## Development workflow

- Before starting a planned task, read its description and relevant acceptance criteria in the implementation plan.
- Follow TDD where applicable: write or update a failing test first, then implement the change.
- Work through plan stages one at a time. Ask the project owner before starting a new stage when the plan requires stage-by-stage approval.
- Read only the documentation, source files, and tests relevant to the current task. Follow links from `AGENTS.md` as needed rather than loading all project documentation by default.

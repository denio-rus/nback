# Agent Instructions

Project: `mind_at_play`, Rails 8.1, Ruby 3.4.4, PostgreSQL.

Technical documentation and implementation plans should be written in English. Code comments should also be in English. Keep user-facing UI localized. Conversations with the project owner may be in Russian.

MVP roadmap: `docs/roadmap/mvp.md`.
Historical planning documents are kept in `docs/archive/`. Do not read them by default; consult them only when a specific historical detail is relevant.

The roadmap describes the remaining path to MVP. Always verify the current repository state rather than treating historical records as outstanding work.

When creating or extending a game, follow the project skill at `.cline/skills/game-creator/SKILL.md`. Use the existing Rails game generator and strategy contract; do not invent a parallel workflow.

## Testing

Follow `docs/development/test-strategy.md` for testing principles, TDD, test selection, and verification commands.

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

- Before starting a task, read its issue or task description and the acceptance criteria relevant to that task.
- Work through plan stages one at a time. Ask the project owner before starting a new stage when the plan requires stage-by-stage approval.
- Read only the documentation, source files, and tests relevant to the current task. Follow links from `AGENTS.md` as needed rather than loading all project documentation by default.

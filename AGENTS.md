# Agent Instructions

Project: `mind_at_play`, Rails 8.1, Ruby 3.4.4, PostgreSQL.

Technical documentation and implementation plans should be written in English. Code comments should also be in English. Keep user-facing UI localized. Conversations with the project owner may be in Russian.

MVP roadmap: `docs/roadmap/mvp.md`.
Historical planning documents are kept in `docs/archive/`. Do not read them by default; consult them only when a specific historical detail is relevant.

The roadmap describes the remaining path to MVP. Always verify the current repository state rather than treating historical records as outstanding work.

When creating or extending a game, follow the project skill at `.cline/skills/game-creator/SKILL.md`. Use the existing Rails game generator and strategy contract; do not invent a parallel workflow.

## Testing

Follow `docs/development/test-strategy.md` for testing principles, TDD, test selection, and verification commands.

## Git workflow

Follow `docs/development/git-workflow.md` for repository, staging, and commit practices.

Never create a commit without explicit authorization from the project owner.

## Development workflow

- Before starting a task, read its issue or task description and the acceptance criteria relevant to that task.
- Work through plan stages one at a time. Ask the project owner before starting a new stage when the plan requires stage-by-stage approval.
- Read only the documentation, source files, and tests relevant to the current task. Follow links from `AGENTS.md` as needed rather than loading all project documentation by default.

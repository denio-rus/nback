# Agent Instructions

Project: `mind_at_play`, Rails 8.1, Ruby 3.4.4, PostgreSQL.

Technical documentation and implementation plans should be written in English. Code comments should also be in English. Keep user-facing UI localized. Conversations with the project owner may be in Russian.

MVP roadmap: `docs/roadmap/mvp.md`.
Historical planning documents are kept in `docs/archive/`. Do not read them by default; consult them only when a specific historical detail is relevant.

The roadmap describes the remaining path to MVP. Always verify the current repository state rather than treating historical records as outstanding work.

## Escalation

Stop and ask the owner when encountering:
- ambiguous requirements or expected behavior;
- conflicts with code, documentation, or ADRs;
- architectural deviations;
- security, privacy, or data integrity risks;
- destructive or irreversible changes;
- decisions with significant long-term consequences.

Do not silently make assumptions or bypass constraints. Resolve routine implementation details independently.

## Test design

When designing or changing a test's in-progress UI, follow the feedback and progress principles in `.cline/skills/game-creator/SKILL.md`.

## Testing

Follow `docs/development/test-strategy.md` for testing principles, TDD, test selection, and verification commands.

## Code Review

When reviewing a change, follow `docs/development/code-review.md`. This is a review-stage document; do not load it during unrelated implementation work.

## Git workflow

Follow `docs/development/git-workflow.md` for repository, staging, and commit practices.

Coding agents may create scoped commits as part of assigned tasks without asking for separate commit authorization. Follow `docs/development/git-workflow.md` for safeguards. Do not merge pull requests without the project owner's explicit approval.

## Development workflow

Follow `docs/development/development-workflow.md` for task investigation, planning, implementation, and project-specific workflows.

# Git Workflow

This document defines repository workflow and commit-safety rules for all contributors and coding agents.

## Scope and Commits

- Keep the task scope and commit scope explicit. A commit should contain one coherent, logically complete change.
- Do not require a change from one task to be carried into the next commit. A commit must not serve as a container for leftover changes.

## Reviewing the Working Tree

- Before staging or committing, inspect `git status` and `git diff`, including untracked files.
- Never include unrelated working-tree changes just because they are present. Leave them untouched.
- If a file contains both task-related and unrelated edits, stage only the relevant hunks. Do not discard, overwrite, or otherwise alter unrelated edits.
- If the scope of an existing change is unclear, stop and ask the project owner before staging it.

## Staging

- Stage only files and hunks that belong to the current task.
- Prefer explicit paths or interactive hunk staging.
- Do not use `git add .` or `git add -A` as a shortcut.

## Commits

- Coding agents are authorized to create commits as a normal part of an assigned implementation task. No separate per-commit approval is required.
- Create commits at coherent milestones; each commit must contain one logically complete, task-related change.
- Before staging or committing, inspect the working tree and diff, including untracked files. Stage only files and hunks belonging to the current task.
- Do not commit unrelated or unexplained working-tree changes.
- Do not amend, rebase, reset, or rewrite existing commits unless the project owner explicitly requests it.
- Creating a commit does not by itself authorize merging a pull request or pushing changes outside the agreed task workflow.

## Work Log

- Update the work log only when the task or project owner calls for it.
- If a work-log entry is part of the current task, include it in that task's own commit; never defer it automatically to a later, unrelated commit.

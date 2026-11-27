---
name: commit
description: Commit changes using Conventional Commits 1.0.0 and keep branch history clean. Use when asked to commit, write or suggest a commit message, split work into commits, amend or fix up a commit, or tidy a branch before a pull request.
---

# Committing changes

Commit only when asked. Each commit is one logical change with a Conventional
Commits subject and, usually, no body. Fixes to work already on the branch go
into the commit they fix, not into a new commit.

## Before committing

1. Run `git status` and `git diff --staged`. Respect what the user already
   staged, including partially staged files.
2. Stage explicit paths or hunks. Never use `git add -A` or `git add .`.
3. If the change fits more than one type, split it into several commits.
   Keep tests and docs in the same commit as the code they cover.
4. Run the relevant checks or tests when the project has them.
5. If the change corrects a commit that is on this branch but not on the
   base branch, fold it into that commit instead (see "Fixing earlier
   commits").

## Message format

Follow [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/#specification):

```
<type>[optional scope][!]: <description>

[optional body]

[optional footer(s)]
```

- **Type:** `feat` adds a feature. `fix` fixes a bug. Otherwise use `build`,
  `chore`, `ci`, `docs`, `perf`, `refactor`, `style` or `test`.
- **Scope:** a noun for a section of the codebase, such as `fix(parser):`.
  Use one only when the repository's recent history uses scopes; match the
  existing names.
- **Description:** lowercase, imperative mood, no trailing period, at most
  about 50 characters. Describe the effect, not the edit: "reject expired
  session tokens", not "update auth.ts".
- **Breaking change:** add `!` before the colon, and add a
  `BREAKING CHANGE: <what breaks and how to migrate>` footer. `BREAKING CHANGE`
  must be uppercase.
- **Footers:** git trailer format, one blank line after the body. Use `-`
  instead of spaces in tokens.
- **Ticket references:** the branch's ticket belongs in the branch name and
  the pull request description, not in each commit. Add a `Refs:` footer only
  when a commit relates to a different issue than the branch, or when it
  points to an external issue that justifies the code, such as an upstream
  bug behind a workaround.

## When to write a body

Default to no body. The code and the subject should explain the change.

Write a body only when a future reader cannot recover the reason from the
code:

- The change is breaking. Explain the impact and the migration path.
- The change deliberately departs from the codebase's conventions, or works
  around an external constraint such as an upstream bug.
- A plausible simpler alternative was rejected for a reason the code does not
  show.

The body explains why, not what or how; the diff shows those. Keep it to a
few sentences, wrapped at 72 columns. Do not list files, restate the diff,
or summarize tests. Larger decisions belong in an ADR or the pull request
description, not in the commit.

## Fixing earlier commits

A branch should merge as a series of clean commits, so commits such as
"fix typo" or "address review" must not survive on it. Rewrite only commits
that are not on the base branch. Never rewrite the base branch.

- **Fix to the latest commit:** `git commit --amend --no-edit`.
- **Fix to an older commit on the branch:** create a fixup, then autosquash:

  ```bash
  git commit --fixup=<sha>
  GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base-branch>
  ```

- **Under active review:** reviewers need to see what changed since their
  last pass. Push `--fixup` commits without squashing, and autosquash only
  when the user says the review is done or asks you to.
- **Already pushed:** rewriting requires `git push --force-with-lease`.
  Ask before pushing.

## Examples

```
fix: reject expired session tokens
```

```
feat(parser): parse nested arrays
```

```
fix: retry uploads with a fixed delay

The storage API rate-limits per connection, so exponential backoff keeps
hitting the limit. A fixed one-second delay stays under it. Remove this
once the upstream issue is resolved.

Refs: https://github.com/example/storage-sdk/issues/482
```

```
feat!: read configuration from environment variables first

BREAKING CHANGE: environment variables now override values in config.toml.
Remove overlapping variables to keep the old behavior.
```

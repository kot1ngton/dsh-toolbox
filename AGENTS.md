# AGENTS.md — maintainer rules for this repository

Read this before changing anything here. It applies to agents and humans.

## What this repository is

A small, opinionated set of Agent Skills for DeepSeek Harness (DSH). Each skill must earn its place: a repeated task, a reproducible failure without the skill, and a tested fix for that failure.

## Layout

```
skills/<name>/SKILL.md      one folder per skill, flat namespace
skills/<name>/references/   optional long-form material loaded on demand
skills/<name>/examples/     worked examples with real verdicts
skills/<name>/scripts/      optional scripts the skill invokes (checkers, generators)
scripts/install-skills.ps1  repo -> user skills dir (DSH)
scripts/verify-skills.ps1   hash-compare installed copies with the repo
scripts/sanitize.ps1        scan tracked files for leaks before publishing
scripts/check-encodings.ps1 fails on non-ASCII bytes in .ps1 files
scripts/check-syntax.ps1    parses every .ps1 and fails on syntax errors
scripts/release.ps1         repo release: tag guard, optional skill bump, checks, commit, tag
tests/baseline/             smoke tests and their results
tests/selftest/             deterministic checker self-test (synthetic vault)
docs/releases/              release notes per repository tag
```

## Rules

1. **No personal data.** No absolute paths of a real machine, no usernames other than the public GitHub handle, no e-mail addresses, no tokens, no project names of private work. Run `scripts/sanitize.ps1` before every publication.
2. **Two copies, one source.** The repository is the source of truth. The working copy lives in `~/.dsh/skills/<name>` and is produced by `scripts/install-skills.ps1`. Never edit the installed copy directly; after editing the repo run install + `scripts/verify-skills.ps1`.
3. **Test before shipping.** Any change to a `SKILL.md` requires a baseline smoke test: a subagent without the skill does the task, the failure is recorded, then the same task is run with the skill. Results go to `tests/baseline/RESULTS.md`.
4. **Size budget.** A `SKILL.md` stays under ~200 lines; heavier material goes to `references/`.
5. **Versions.** SemVer: patch = wording/false-positive fixes, minor = new checks or changed procedure, major = changed trigger/contract. Repository releases and skill versions are independent: `release.ps1 <repo-version>` tags the repository (the version must be greater than the latest tag), while an optional `-Skill <name> -SkillVersion <x.y.z>` bumps one skill (the version must increase for that skill). Add the matching `CHANGELOG.md` entry either way.
6. **Changelog.** Keep a Changelog format. Every user-visible change gets an entry under Added / Changed / Fixed / Removed.
7. **Commits.** Conventional-ish: `feat:`, `fix:`, `docs:`, `chore:`. One reason per commit.
8. **Publishing is explicit.** Never `git push`, create tags, or create releases without an explicit instruction from the repository owner in the current conversation. The token in the credential manager is not permission.
9. **No third-party code** unless its license is compatible and the origin is credited in the commit message and README.
10. **Language.** Repository content is English. Maintainer notes may be in Russian in `drafts/` (gitignored).

## Commands

```powershell
.\scripts\install-skills.ps1      # repo -> ~/.dsh/skills
.\scripts\verify-skills.ps1       # report missing/stale installed copies
.\scripts\sanitize.ps1            # leak scan; exits 1 if anything is found
.\scripts\check-encodings.ps1     # .ps1 must stay ASCII (PowerShell 5.1 trap)
.\scripts\check-syntax.ps1        # every .ps1 must parse (catches interpolation bugs)
.\tests\selftest\run.ps1          # synthetic vault; asserts checker findings
.\scripts\release.ps1 0.1.2                                  # repo release: checks, commit, tag (no push)
.\scripts\release.ps1 0.1.2 -Skill vault-librarian -SkillVersion 0.2.3   # repo release + one skill bump
```

## Commit identity

Repository-local identity, never global:

```
user.name  = kot1ngton
user.email = <github-id>+kot1ngton@users.noreply.github.com
```

## Release review

Trigger a fresh-context reviewer before any release (tag) and before merging a change that touches `SKILL.md`, the install/release scripts, or more than three files.

- The reviewer is a separate subagent with a clean context. It reads only; it must not edit files.
- Inputs: `git diff <last-tag>..HEAD`, the changed `SKILL.md`, `tests/baseline/RESULTS.md`, the `sanitize.ps1` output.
- Output: findings ordered by severity with file paths and concrete risk, then one verdict: `ready to tag` or `fix first`.
- Prompt template: `tests/review/PROMPT.md`.
- Budget: roughly 15–40% extra tokens for the reviewed change. That is why it runs on demand, not on every edit.
- Record the verdict in the commit message or release notes (a `review: ready to tag` line is enough).

## Backups

For this repository **git is the backup mechanism**: a commit is the snapshot, `git diff` / `git checkout` is the restore. Do not create `_backup/` snapshots for tracked files inside this repository — it duplicates history and pollutes the workspace.

The workspace-level snapshot policy in the global `AGENTS.md` applies only to untracked or out-of-repo operations: bulk moves, mass replacements, changes outside git, and anything under `drafts/` that is not committed.

If a risky operation touches untracked files, take a snapshot first and delete it only after the owner confirms.

## Definition of done for a skill change

- Baseline test recorded in `tests/baseline/RESULTS.md`.
- `tests/selftest/run.ps1` passes, `scripts/check-encodings.ps1` and `scripts/check-syntax.ps1` are clean.
- `scripts/sanitize.ps1` clean.
- `scripts/verify-skills.ps1` shows the installed copy matching the repo.
- `CHANGELOG.md` and `SKILL.md` version agree.
- Release review verdict recorded (`review: ready to tag`) when a release is being prepared.
- Diff reviewed by the owner before any push.

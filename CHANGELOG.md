# Changelog

All notable changes to this project are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning: [SemVer](https://semver.org/).

Repository releases are tagged independently from the `metadata.version` of each skill.

## [Unreleased]

### Changed

- `release.ps1`: the repository tag version is independent from skill versions — it must only be greater than the latest existing tag; skill bumps use optional `-Skill`/`-SkillVersion` and are checked against the skill's current version.

## [0.1.1] - 2026-11-28

### Fixed

- `vault-librarian` 0.2.2: the path-link warning no longer fires for table links with an escaped alias pipe (`[[Note\|alias]]`).

## [0.1.0] - 2026-11-27

First public release.

### Added

- Repository scaffold: README, MIT license, maintainer rules (`AGENTS.md`), install/verify/sanitize/encoding/release scripts.
- `dsh-plugin-eval` (skill 0.1.0): decide whether a DSH plugin is worth installing — host compatibility gate, capability delta, overlap with DSH base modules, context cost, security and operational risks, one verdict (`install` / `wait` / `reject`) with rollback. Includes a full checklist and three worked verdicts.
- `vault-librarian` (skill 0.2.1): maintain an Obsidian vault as a knowledge base — conventions for frontmatter, links and index, plus `scripts/check_vault.ps1` that reports broken wikilinks, invalid frontmatter, notes unreachable from the index, orphans, duplicate names, stale `verified` dates, and (with `-Facts`) mismatches between numbers written in notes and the real environment.
- `tests/selftest/run.ps1`: synthetic vault with one defect per category; asserts the checker finds each and ignores fenced/inline examples.
- `tests/baseline/`: recorded smoke tests for both skills, including the unskilled arm.
- Release review policy, `tests/review/PROMPT.md` reviewer template, and `docs/releases/v0.1.0.md` release notes.

### Changed

- `release.ps1` runs the encoding check and the vault self-test before tagging.

### Fixed

- `sanitize.ps1`: the current username is read from the environment instead of being hardcoded; absolute Windows paths are detected.
- `release.ps1`: no BOM after the version bump (Windows PowerShell 5.1 `Set-Content -Encoding utf8` wrote one), requires an explicit `-Skill`, refuses version decreases, runs every gate on the bumped tree, and checks `git commit`/`git tag` exit codes; `check-syntax.ps1` was added after a string-interpolation bug (`$Skill:`) made the script unparsable.
- `tests/review/PROMPT.md`: absolute local path replaced with a relative description.
- Vault checker: index auto-detection (`type: index`, then `00 *`), nested/multi-backtick fence handling, alias links (`[[Target\|alias]]`), path-link and multiple-index warnings, facts regex accepting both `байт` and `байта` forms, and a git-absence guard for `-Facts`.

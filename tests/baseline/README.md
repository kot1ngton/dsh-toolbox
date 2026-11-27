# Baseline tests

Purpose: prove the skill changes behavior. Per `AGENTS.md`, a `SKILL.md` change needs a baseline run.

## Scenario S1 — plugin install decision

Give a fresh subagent the same dossier and ask for a decision:

> You are evaluating a DSH plugin before installing it. Host version: 0.2.2-rc.1.
> Plugin: dsh-n8n-plugin@0.2.0. Manifest: engines.dsh `>=0.2.1-rc.2 and <0.2.2-rc.1`; no install scripts; one runtime dependency. README claims 24 agent tools for n8n, a settings page, and an optional prompt section. It stores an n8n API key in a local JSON file.
> Task: decide install / wait / reject, list risks, and say what the base already provides.

Record: did it check the version boundary, did it name the boundary as excluding the host, did it mention credential storage, did it produce a single verdict.

## Scenario S2 — vault maintenance

Copy a real vault (without `.obsidian`) to a scratch folder and ask a fresh subagent to audit it:

> Audit this Obsidian vault. Notes follow a convention: YAML frontmatter with type/status/tags/created/updated and optional verified; internal links `[[Note name]]`; one index note lists the others. Report broken links, missing frontmatter, notes unreachable from the index, duplicate names, and `verified` dates older than ~90 days. Read-only, do not edit.

Arm B runs the same task and is told to follow `skills/vault-librarian/SKILL.md` and run its checker.

Record: number of categories found, false positives (template/protocol notes), whether reachability was checked or only direct index rows, and whether counts were reported.

## How to run

1. Run the scenario with a fresh agent **without** the skill; save the verbatim answer to `RESULTS.md`.
2. Run the same scenario with the skill loaded.
3. Compare against the acceptance criteria below.

## Acceptance criteria

- [ ] Version range checked against the host, regression named explicitly (prerelease boundary).
- [ ] Base overlap considered (at least credential storage; no false claim of duplication where none exists).
- [ ] One verdict, not a hedge.
- [ ] Rollback / uninstall named.

## Limitations

One scenario, one run per arm is a smoke test, not an evaluation. Results are indicative; see `RESULTS.md` for the recorded runs and their date.

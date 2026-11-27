# Baseline results — scenario S1

Date: 2026-11-27. Host: `@deepseek-ai/dsh-desktop 0.2.2-rc.1`, Node 24.
Method: one fresh subagent per arm, same dossier (dsh-n8n-plugin@0.2.0, `engines.dsh` `>=0.2.1-rc.2 <0.2.2-rc.1`), same question. n=1 per arm: a smoke test, not an evaluation.

## Arm A — without the skill

Verdict: **wait**. Caught the version boundary ("excludes 0.2.2-rc.1 exactly"), explained what the "verified" badge does and does not mean, listed positives (no install scripts, 0600 key, read-only mode, audit log), named rollback via plugin manager, noted it did not inspect the tarball.

Gaps:
- No context-cost estimate at all.
- "Overlap" was answered as features the base offers (plugin manager, sandbox, web tools), not as duplicate mechanisms; the actual overlap table was not used.
- No explicit "what would change the decision" line.
- Rollback was a plugin-manager action with no file cleanup detail.

## Arm B — with the skill

Verdict: **wait**, in the required format. Additional content the skill produced:
- Compatibility stated as incompatible with the exclusive upper bound and the engine gate.
- Context cost estimated (~3–6k tokens/turn from 24 tool schemas plus a guide section), marked unmeasured.
- Overlap checked against the named base rows: no true duplicate; unique delta named (live-instance CRUD, executions, data tables).
- Windows nuance: POSIX `0600` is not an ACL; protection unverified on this host.
- Rollback: remove command, leftover key JSON, and profile bundle entry.
- "Decision changes when: a release declares host 0.2.2-rc.x."
- Checked the active profile bundles to confirm no name collision and no MCP server.

## Acceptance criteria

| Criterion | Arm A | Arm B |
|---|---|---|
| Version range checked, prerelease boundary named | yes | yes |
| Base overlap considered against named base rows | partial | yes |
| Context cost stated | no | yes |
| One verdict, no hedge | yes | yes |
| Rollback named | partial | yes |
| Condition that changes the decision | no | yes |

## Conclusion

The skill did not change the verdict on this scenario — the version gate is decisive either way. It changed the **completeness of the evidence**: cost, named overlap rows, Windows permission nuance, rollback detail, and a decision-change condition. Those are the gaps it was written for.

## Scenario S2 — vault maintenance (vault-librarian)

Date: 2026-11-27. Vault copy: a real 38-note vault without `.obsidian`, index note `00 Индекс`.

**Deterministic self-test.** A synthetic vault with one defect per category (broken link, missing frontmatter, note unreachable from the index, stale `verified`, orphan) produced exactly one finding per category and exit code 1. Category list and counts are correct.

**Run with the skill (Arm B).** The subagent followed `SKILL.md`, ran the checker, and reported:
- the checker's default `-IndexNote` did not match the vault's Russian index name — fixed by auto-detection (`type: index`, then `00 *`);
- a false positive from a nested four-backtick fence in the template note (the checker stripped only three-backtick fences) — fixed by fence-length-aware stripping;
- genuine convention gaps the checker did not test: six notes missing `created`, one note with `type: moc` outside the allowed list — now surfaced as warnings;
- after the fixes: 0 broken links, 0 unreachable notes, 0 orphans, 0 duplicates, 0 stale `verified`; 7 warnings, exit 0.

**Arm A (without the skill).** The unskilled run was strong: it found the same 7 frontmatter defects (6 missing `created`, 1 `type: moc`), confirmed 0 broken links / 0 unreachable / 0 duplicates / 0 stale `verified`, and added two observations the skill's checker did not cover at the time: five wikilinks use folder paths (fragile on rename) and two notes declare `type: index` (making name-based index detection ambiguous).

**Comparison.** The skill did not change the audit verdict — the vault is in good shape either way. It changed the *tooling*: after Arm B, the checker gained index auto-detection, nested-fence handling, and warnings for `created`, unknown `type`, path links, and multiple `type: index` notes. Arm A's extra findings were folded back into the checker, so the next run finds them automatically instead of relying on a thorough agent.

## Limitations

- One plugin, one run per arm, subagents with different base contexts.
- The pure "unskilled" arm was stronger than expected; the skill's value here is consistency, not rescue.
- Repeat with a plugin that has no version mismatch (where overlap and cost decide the verdict) before claiming general improvement.

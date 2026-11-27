---
name: dsh-plugin-eval
description: Use when deciding whether to install a DeepSeek Harness (DSH) plugin or bundle — before `dsh plugin add`, when comparing plugins, or when a marketplace page looks promising. Produces host compatibility, overlap with base features, context cost, and risk, then one verdict.
license: MIT
metadata:
  version: "0.1.0"
---

# DSH plugin evaluation

A plugin is executable code inside the host plus prompt tokens on every turn. Editing a README's claims is not evaluation. Produce one decision.

## Inputs to collect

Read these before judging; do not guess:

- **Host version**: `package.json` of the shipped app (`@deepseek-ai/dsh-desktop` or `@deepseek-ai/dsh`), or `dsh --version`.
- **Plugin manifest**: `package.json` → version, `engines.dsh`, `dsh.engines.dsh`, peer dependencies, `scripts` (install/postinstall/prepare), runtime dependencies.
- **README**: what it registers (tools, hooks, prompt sections, UI pages, commands), config keys, credentials, storage paths, network endpoints.
- **Marketplace metadata**: badge "verified" usually means install smoke test, not security review.

If the host version cannot be determined, stop: say so and ask.

## Procedure

1. **Compatibility gate.** Check the declared DSH range against the host version. SemVer prereleases are ordered: `0.2.2-rc.1 < 0.2.2-rc.5`, and a range ending `< 0.2.2-rc.1` **excludes** `0.2.2-rc.1`. Verdict: compatible / untested / incompatible.
2. **Capability delta.** List what the plugin adds: N tools, prompt section (always injected?), hooks, UI page, commands. If it adds only a display page or duplicated accounting, say so.
3. **Overlap with the base.** Compare with DSH base rows that already exist: `compaction-basic`, `tool-result-pruner`, `spill-policy`, `token-meter`, `session-stats`, `mcp-resources`, `skill-filesystem`, `agent-instructions`. Name the duplicate mechanism, not the vibe.
4. **Context cost per turn.** Estimate the always-injected prompt text plus the model-facing tool schemas. Treat author numbers as upper bounds. If unknown, say "unmeasured".
5. **Security and operations.** Executable hooks, credential use and where they are stored, API keys, network endpoints, files written outside the workspace, install scripts, loopback-only assumptions, audit log, uninstall cleanliness.
6. **Integration risk.** Version pins, peer deps, multiple providers of the same surface (e.g. a second skill provider), name collisions, conflict with installed plugins.

## Verdict format

```text
Plugin: <name>@<version>
Host: <version>
Compatibility: compatible | untested (reason) | incompatible (reason)
Adds: <tools / hooks / UI / prompt>
Overlaps: <base rows or installed plugins>
Context cost: ~N tokens/turn (basis) | unmeasured
Risks: <2-3 concrete bullets>
Decision: install | wait | reject
Rollback: <remove command + config cleanup>
```

One verdict per plugin. No "maybe", no hedge paragraphs. Under 500 words.

## Hard rules

- Evaluation is read-only: never install during it.
- Do not credit README claims about savings or compatibility; verify from the manifest.
- "Verified" in a catalog is not a security audit; say that explicitly when it matters.
- If the decision depends on how you work (e.g. big tool outputs), state the condition and make the condition part of the verdict.
- Prefer `wait` over `install` when the only blocker is a version mismatch: it will change by itself.

## References

- `references/checklist.md` — full checklist with the base-module table.
- `examples/verdicts.md` — three worked verdicts for real DSH plugins.

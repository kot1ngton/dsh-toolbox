# Worked verdicts

Real evaluations, shortened. Names and versions are as published; no private data.

## 1. dsh-n8n-plugin — wait (version boundary)

```text
Plugin: dsh-n8n-plugin@0.2.0
Host: 0.2.2-rc.1
Compatibility: incompatible — engines.dsh is ">=0.2.1-rc.2 <0.2.2-rc.1"; 0.2.2-rc.1 is the excluded upper bound
Adds: 24 n8n_* tools (workflows, executions, webhooks, tags, credentials, variables, data tables), settings page, optional prompt section
Overlaps: nothing in base (no n8n integration), but it is a second credential store
Context cost: 24 tool schemas + guidance section (unmeasured)
Risks: API keys stored locally; publishing workflows affects production triggers; version range excludes current host
Decision: wait
Rollback: dsh plugin --profile <p> remove dsh-n8n-plugin
```

## 2. dsh-dcp — reject (duplicate + version pin)

```text
Plugin: dsh-dcp@0.1.0-rc.6
Host: 0.2.2-rc.1
Compatibility: incompatible — peer pinned to 0.1.1-rc.2
Adds: compress tool, /dcp commands, pruning/compaction rules
Overlaps: compaction-basic, tool-result-pruner (same job, model-driven instead of automatic)
Decision: reject
Why: pinned to an older host and duplicates the existing compaction surface.
```

## 3. dsh-readprune — wait (conditional value)

```text
Plugin: dsh-readprune@0.6.0
Host: 0.2.2-rc.1
Compatibility: untested — no declared host range
Adds: read_range, tool_catalog, fetch_recall; head/tail shaping of web and shell results
Overlaps: spill-policy partly; read-with-offset workflow partly
Context cost: ~160 tokens/turn for the prefer-read_range section, plus 3 tool schemas
Risks: archived pruned bodies are plain files; symbol mode is textual; takes effect only if the agent chooses read_range
Decision: wait
What would change it: workloads that print large tool output directly into context, or a measured >20% context reduction in a real session.
```

## Pattern

The verdict is short because the evidence is collected first. If you cannot fill `Compatibility` or `Overlaps`, you are not ready to decide.

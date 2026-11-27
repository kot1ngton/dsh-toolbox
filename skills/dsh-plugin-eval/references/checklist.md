# Evaluation checklist

Use with `SKILL.md`. Every item either produces evidence or is marked "unknown".

## 1. Manifest facts

| Field | Look for | Why |
|---|---|---|
| `version` | plugin version | pin in the verdict |
| `engines.dsh`, `dsh.engines.dsh` | supported host range | hard gate |
| `peerDependencies` | `@deepseek-ai/dsh-*` pins | exact pins break on other hosts |
| `dependencies` | runtime deps added to the host | supply chain and size |
| `scripts` | `install`, `postinstall`, `prepare` | code execution at install time |
| `dsh.bundle`, `cordis.patch.yml` | rows inserted into the profile | what actually gets mounted |

## 2. Base modules already in DSH

Before calling something new, check the base:

| Base row | Already provides |
|---|---|
| `compaction-basic` | automatic context compaction |
| `tool-result-pruner` | pruning old tool results at compaction |
| `spill-policy` | large outputs written to disk |
| `token-meter` | token accounting |
| `session-stats` | per-session usage display |
| `mcp-resources` | MCP server tool integration |
| `skill-filesystem` | filesystem skills provider |
| `agent-instructions` | AGENTS.md / CLAUDE.md loading |

If the plugin only shows or trims what these already handle, the delta is cosmetic.

## 3. Context cost

- Always-injected prompt section: ask the author or measure the text; multiply by turns.
- Tool schemas: each tool adds description + parameters to every request. 20 tools can cost thousands of tokens per turn.
- A guide section that is injected every turn is a recurring cost; a skill loaded on demand is not.
- Report cost per turn and, if the plugin claims session savings, the baseline it compares against.

## 4. Security and operations

- [ ] install/postinstall scripts? what do they run?
- [ ] credentials or API keys? where stored, permissions, masked in output?
- [ ] POSIX-style permissions claimed (`0600`)? On Windows they are not enforced the same way — check the actual ACL behavior, not the README claim.
- [ ] network endpoints? which hosts, TLS assumptions?
- [ ] files written outside the workspace?
- [ ] hooks that rewrite context or tool results? reversible?
- [ ] loopback-only routes, or exposed HTTP?
- [ ] uninstall: `dsh plugin remove`, leftover config rows, leftover state files?

## 5. Verdict discipline

- `install` — compatible, adds something the base doesn't, cost justified, risks acceptable.
- `wait` — blocked by version or a missing prerequisite that is expected to change.
- `reject` — duplicated, incompatible by design, unsafe, or cost not justified.
- Name what would change the decision ("host >= 0.2.2-rc.5", "if MCP servers with large schemas are added").

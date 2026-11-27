# dsh-toolbox

Agent Skills for [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) (DSH) and any agent that reads `SKILL.md`.

**Status: early (0.x).** Two skills: `dsh-plugin-eval` (0.1.0) and `vault-librarian` (0.2.1). Repository releases are tagged independently from per-skill versions — see [CHANGELOG.md](CHANGELOG.md).

## Skills

| Skill | What it does |
|---|---|
| `dsh-plugin-eval` | Decides whether a DSH plugin is worth installing: host compatibility, duplicate base features, prompt cost, permissions, and a clear verdict. |
| `vault-librarian` | Keeps an Obsidian vault maintainable: valid frontmatter, working `[[links]]`, index reachability, stale `verified` dates — with a bundled checker script. |

## Why

DSH plugin catalogs list thousands of packages. They do not answer the three questions that matter before `dsh plugin add`:

1. Will it install on **my** host version?
2. What does it add that the base does not already do?
3. How much context does it cost on **every** turn?

`dsh-plugin-eval` turns those into a repeatable checklist and a one-screen verdict.

## Install

Copy the skill folder into your agent's skills directory:

| Agent | Path |
|---|---|
| DSH | `%USERPROFILE%\.dsh\skills\<skill-name>` (Windows) or `~/.dsh/skills/<skill-name>` |
| Claude Code | `~/.claude/skills/<skill-name>` |
| Codex / compatible | `~/.agents/skills/<skill-name>` |

PowerShell (installs every skill in this repo into DSH):

```powershell
.\scripts\install-skills.ps1
```

If PowerShell blocks local scripts by execution policy, run them explicitly:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install-skills.ps1
```

Verify that the installed copy matches the repository:

```powershell
.\scripts\verify-skills.ps1
```

After installation, the skill appears in the agent's skill catalog when the skills provider rescans the directory. If a new skill does not appear, restart the agent app.

## Windows notes

- Local `.ps1` files may be blocked by the execution policy. Run them explicitly:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-skills.ps1`.
- All PowerShell scripts here are ASCII-only on purpose. Windows PowerShell 5.1 reads UTF-8 without a BOM as ANSI, so non-ASCII literals corrupt and break parsing; use `\uXXXX` regex escapes when non-Latin text is genuinely needed.
- DSH skills live in `%USERPROFILE%\.dsh\skills\<skill-name>\SKILL.md`.

## Limits

- This is a **judgement aid**, not a security audit. Marketplace "verified" badges usually mean "installs and boots", not "safe".
- README claims about savings, compatibility, and behavior are treated as unverified until checked against `package.json` and source.
- Written for DSH; the overlap and context-cost parts assume DSH base modules.

## Repository layout

```
skills/<name>/SKILL.md   skills themselves
scripts/                 install, verify, sanitize, encodings, release helpers
tests/baseline/          smoke tests used while developing skills
tests/selftest/          deterministic checker self-test (synthetic vault)
tests/review/            release reviewer prompt and template
docs/releases/           release notes per repository tag
AGENTS.md                maintainer rules for agents working in this repo
CHANGELOG.md             Keep a Changelog
```

## License

MIT — see [LICENSE](LICENSE).

---
name: vault-librarian
description: Use when maintaining an Obsidian vault as a knowledge base — creating, renaming, linking, indexing, or auditing notes, or when notes must follow a frontmatter/link/index convention. Not for Obsidian syntax questions (use obsidian-markdown) and not for editing a single note's prose.
license: MIT
metadata:
  version: "0.2.2"
---

# Vault librarian

Keep an Obsidian vault navigable: valid frontmatter, working `[[links]]`, every note reachable from the index, and honest `verified` dates. This is maintenance, not prose writing.

## Locate the vault

1. If the user gave a path, use it.
2. Otherwise read the vault list from `%APPDATA%\obsidian\obsidian.json` (Windows) or `~/.config/obsidian/obsidian.json` and ask which one when there is more than one.
3. Never guess between two vaults.

## Workflow

1. **Baseline.** Run the checker before editing:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_vault.ps1 -Vault "<vault path>"
   ```

   Record the counts. Do not fix findings you were not asked to fix; note them.
2. **Edit.** Apply only the requested change, following `references/conventions.md` in this skill.
3. **Re-check.** Run the checker again. New problems are yours; pre-existing ones are reported, not silently fixed.
4. **Report.** What changed, what the checker now says, what remains and why.

## Non-negotiables

- Do not reformat or reorder existing notes; one task, one reason for the diff.
- Do not delete or rename notes without explicit confirmation; a rename must update every `[[link]]` and the index in the same change.
- No secrets, tokens, e-mail addresses, or private machine paths inside notes you create for publication.
- `verified:` only on facts checked by a command or a source, with the date of that check. Never copy an old date forward.
- If a link target does not exist, either create the note or leave the link as plain text — do not invent content.

## Conventions

See `references/conventions.md`. Summary: `<NN> <Title>.md` naming, frontmatter block with `type`, `status`, `tags`, `created`, `updated`; new notes added to the index; links are `[[Note name]]` without `.md`.

## Checker output

`check_vault.ps1` reports: broken wikilinks, notes missing required frontmatter (`type`, `status`, `updated`), notes unreachable from the index, orphan notes, duplicate note names, `verified` dates older than `-MaxAgeDays` (default 90), plus warnings for a missing `created` field, `type` values outside `-AllowedTypes`, links that carry a folder path (fragile on rename), and several notes declaring `type: index` (ambiguous auto-detection).

The index note is detected automatically (frontmatter `type: index`, else a note named `00 *`). Pass `-IndexNote "<name>"` to override; use `-Exclude '<regex>'` to skip template notes that intentionally contain placeholder links.

Exit code 1 means broken links or invalid frontmatter; exit code 0 means only warnings. Note that a genuine project convention gap (like a missing `created` field) is a warning, not a failure — report it, do not silently "fix" notes that were not in scope.

Fenced code blocks of any length (including nested fences) and inline code are stripped before link extraction, so `[[example]]` written as an example is not treated as a link.

## Derived facts (`-Facts`)

Counts and versions written by hand are the fastest thing to rot. With `-Facts` the checker compares notes against the real environment and reports mismatches:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_vault.ps1 -Vault "<vault>" -Facts `
  -SkillsDir "$env:USERPROFILE\.dsh\skills" -AgentsFile "$env:USERPROFILE\.dsh\AGENTS.md" -Repo "<repo path>"
```

It checks: claimed catalog size (`N записей`) and user-skill count against installed `SKILL.md` directories (plus `-BundledSkills`, default 8); claimed `AGENTS.md` bytes/lines/sections against the file; claimed commit counts against `git rev-list --count HEAD` in `-Repo`. These are warnings; fix the note, not the script. If `git` is unavailable the commit check is skipped.

**Limitation:** the fact patterns match Russian wording (`записей`, `байт`, `коммит`). A vault written in another language silently produces zero mismatches — translate the patterns in the script before relying on `-Facts` there.

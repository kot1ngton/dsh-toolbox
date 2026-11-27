# Conventions for a maintainable vault

These rules are the defaults. If the vault already has its own protocol note, that note wins; adapt, do not overwrite.

## Files

- Name: `<two-digit number> <Title>.md` in flat vaults, or the folder's existing scheme in hierarchical vaults.
- One note, one topic. Split when a note mixes two subjects.
- Do not use `—`, `:`, `/`, `?`, `*` in file names.

## Frontmatter

```yaml
---
type: index | reference | registry | guide | log | ideas | checklist
status: active | draft | open | archive | verified
tags:
  - <vault-tag>
  - <topic-tag>
created: YYYY-MM-DD
updated: YYYY-MM-DD
verified: YYYY-MM-DD   # only for facts checked on that date
---
```

- `type`, `status` and `updated` are required; `created` is strongly recommended (the checker warns when it is missing); `verified` is optional.
- Update `updated` on every content change. `verified` only after a fresh check.

## Links

- Internal links: `[[Note name]]`, no `.md`, no path unless names collide.
- A link must point at an existing note. Creating a note just to satisfy a link is allowed only when the content is real.
- The index must link every note, or the note is unreachable.
- External sources: markdown links with the access date when the fact is checkable.

## Index

- Every vault has one index note that lists the others, grouped by purpose.
- Adding a note without adding an index row is an incomplete change.
- Removing a note requires removing its index row in the same change.

## Dates and staleness

- `verified` older than ~90 days means "re-check before relying on it".
- Environment facts (versions, paths) go stale fastest; decisions and rationale age slowest.

## Editing discipline

- Minimal diff; no reformatting of untouched lines.
- Keep the author's wording; maintenance is not copy-editing.
- Record destructive or structural changes in the vault's decision log.

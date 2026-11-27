# Self-test for the vault checker: builds a temporary vault with one defect per
# category and asserts that the checker reports each one. ASCII-only on purpose
# (Windows PowerShell 5.1 misreads UTF-8 without a BOM). Single-quoted here-strings
# keep backticks literal, which matters for fenced code blocks.
param(
    [string]$Checker = (Join-Path $PSScriptRoot "..\..\skills\vault-librarian\scripts\check_vault.ps1")
)

$ErrorActionPreference = "Stop"
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("vault-selftest-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Write-Note([string]$name, [string]$text) {
    Set-Content -Path (Join-Path $tmp $name) -Value $text -Encoding UTF8
}

Write-Note "00 Index.md" @'
---
type: index
status: active
created: 2026-01-01
updated: 2026-01-01
---
# Index
- [[01 Good]]
- [[02 NoFrontmatter]]
'@

Write-Note "01 Good.md" @'
---
type: reference
status: active
created: 2026-01-01
updated: 2026-01-01
verified: 2020-01-01
---
# Good
- alias link: [[02 NoFrontmatter|alias]]
- broken link: [[03 Missing]]
- fenced example below must be ignored

````markdown
[[04 Unreachable]]
[[09 Missing]]
````

- inline example must be ignored: `[[08 Gone]]`
'@

Write-Note "02 NoFrontmatter.md" @'
# No frontmatter
Body without links.
'@

Write-Note "04 Unreachable.md" @'
---
type: reference
status: active
created: 2026-01-01
updated: 2026-01-01
---
# Unreachable
No links point here.
'@

Write-Note "05 Template.md" @'
---
type: guide
status: active
created: 2026-01-01
updated: 2026-01-01
---
# Template
````markdown
[[10 Placeholder]]
````
'@

$output = & powershell -NoProfile -ExecutionPolicy Bypass -File $Checker -Vault $tmp -Json 2>$null
$exitCode = $LASTEXITCODE
$result = $output | ConvertFrom-Json

$fail = 0
function Check([bool]$condition, [string]$message) {
    if ($condition) { Write-Output "ok   $message" }
    else { Write-Output "FAIL $message"; $script:fail++ }
}

$broken = (@($result.brokenLinks) -join "`n")
$fm = (@($result.frontmatter) -join "`n")
$unreach = (@($result.unreachable) -join "`n")
$stale = (@($result.staleVerified) -join "`n")

Check ($exitCode -eq 1) "checker exits 1 when broken links and bad frontmatter exist"
Check ($broken -match '03 Missing') "broken link detected"
Check (-not ($broken -match '09 Missing')) "fenced 3-backtick block inside 4-backtick fence ignored"
Check (-not ($broken -match '08 Gone')) "inline code ignored"
Check (-not ($broken -match '10 Placeholder')) "template placeholder in fence ignored"
Check ($fm -match '02 NoFrontmatter') "missing frontmatter detected"
Check ($unreach -match '04 Unreachable') "note unreachable from index detected"
Check ($stale -match '01 Good') "stale verified date detected"

Remove-Item $tmp -Recurse -Force

if ($fail -gt 0) {
    Write-Output "selftest: $fail check(s) failed"
    exit 1
}
Write-Output "selftest: all checks passed"
exit 0

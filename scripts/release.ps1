# Prepares a release: one skill's version bump, gates on the bumped tree, commit, tag.
# Never pushes. ASCII-only (Windows PowerShell 5.1 trap).
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [Parameter(Mandatory = $true)][string]$Skill
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$skillsRoot = Join-Path $root "skills"

if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "Version must look like 0.2.0" }

$changelog = Join-Path $root "CHANGELOG.md"
if (-not (Select-String -Path $changelog -Pattern "## [$Version]" -SimpleMatch)) {
    throw "CHANGELOG.md has no '## [$Version]' section"
}

$skillDir = Join-Path $skillsRoot $Skill
$skillMd = Join-Path $skillDir "SKILL.md"
if (-not (Test-Path $skillMd)) { throw "skill not found: $Skill" }

$text = Get-Content $skillMd -Raw -Encoding UTF8
$current = [regex]::Match($text, '(?m)^\s*version:\s*"([^"]+)"')
if (-not $current.Success) { throw "no metadata.version in $skillMd" }
$currentVersion = [version]$current.Groups[1].Value
$targetVersion = [version]$Version
if ($targetVersion -lt $currentVersion) {
    throw ("refusing version decrease for {0}: current {1}, target {2}" -f $Skill, $currentVersion, $targetVersion)
}

$text = $text -replace '(?m)^(\s*)version:\s*"[^"]+"', "`$1version: `"$Version`""
# UTF8Encoding($false) writes without a BOM; Set-Content -Encoding utf8 adds one on Windows PowerShell 5.1.
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($skillMd, $text, $utf8NoBom)

$firstBytes = [System.IO.File]::ReadAllBytes($skillMd)
if ($firstBytes.Length -lt 3 -or $firstBytes[0] -ne 45 -or $firstBytes[1] -ne 45 -or $firstBytes[2] -ne 45) {
    throw "frontmatter delimiter is not the first bytes of $skillMd after the version bump"
}
Write-Output "version -> $Version : $Skill"

# Gates run on the bumped tree, so the commit and tag certify what is actually released.
function Invoke-Gate([string]$name, [string]$path, [string[]]$arguments) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $path @arguments
    if ($LASTEXITCODE -ne 0) { throw "release gate failed: $name" }
}

Invoke-Gate "install-skills" (Join-Path $PSScriptRoot "install-skills.ps1") @()
Invoke-Gate "verify-skills" (Join-Path $PSScriptRoot "verify-skills.ps1") @()
Invoke-Gate "sanitize" (Join-Path $PSScriptRoot "sanitize.ps1") @()
Invoke-Gate "check-encodings" (Join-Path $PSScriptRoot "check-encodings.ps1") @()
Invoke-Gate "check-syntax" (Join-Path $PSScriptRoot "check-syntax.ps1") @()
Invoke-Gate "selftest" (Join-Path $root "tests\selftest\run.ps1") @()

Set-Location $root
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) { throw "nothing to commit for v$Version" }

git commit -m "chore(release): v$Version (review: ready to tag)"
if ($LASTEXITCODE -ne 0) { throw "git commit failed; not tagging" }

git tag "v$Version"
if ($LASTEXITCODE -ne 0) { throw "git tag failed" }

Write-Output ""
Write-Output "Tagged v$Version locally. Nothing was pushed."
Write-Output "Publish with:"
Write-Output "  git push origin main --tags"

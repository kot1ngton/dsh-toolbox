# Prepares a repository release: validates the repo version against existing tags,
# optionally bumps one skill, runs gates, commits and tags. Never pushes.
# ASCII-only (Windows PowerShell 5.1 trap).
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [string]$Skill = '',
    [string]$SkillVersion = ''
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "Version must look like 0.1.2" }
if ($Skill -and -not $SkillVersion) { throw "SkillVersion is required when -Skill is used" }
if ($SkillVersion -and -not $Skill) { throw "-Skill is required when -SkillVersion is used" }

$changelog = Join-Path $root "CHANGELOG.md"
if (-not (Select-String -Path $changelog -Pattern "## [$Version]" -SimpleMatch)) {
    throw "CHANGELOG.md has no '## [$Version]' section"
}

# Repository version is independent of skill versions: it only has to be newer
# than the latest existing repository tag.
$tags = @(& git tag -l 'v*')
$latest = $null
foreach ($t in $tags) {
    $v = $t -replace '^v', ''
    if ($v -match '^\d+\.\d+\.\d+$') {
        if ($null -eq $latest -or [version]$v -gt [version]$latest) { $latest = $v }
    }
}
if ($latest -and ([version]$Version -le [version]$latest)) {
    throw ("repository version must be greater than the latest tag v{0}" -f $latest)
}

if ($Skill) {
    $skillMd = Join-Path (Join-Path (Join-Path $root "skills") $Skill) "SKILL.md"
    if (-not (Test-Path $skillMd)) { throw "skill not found: $Skill" }
    if ($SkillVersion -notmatch '^\d+\.\d+\.\d+$') { throw "SkillVersion must look like 0.2.3" }

    $text = Get-Content $skillMd -Raw -Encoding UTF8
    $current = [regex]::Match($text, '(?m)^\s*version:\s*"([^"]+)"')
    if (-not $current.Success) { throw "no metadata.version in $skillMd" }
    if ([version]$SkillVersion -le [version]$current.Groups[1].Value) {
        throw ("skill version must increase for {0}: current {1}, target {2}" -f $Skill, $current.Groups[1].Value, $SkillVersion)
    }

    $text = $text -replace '(?m)^(\s*)version:\s*"[^"]+"', "`$1version: `"$SkillVersion`""
    # UTF8Encoding($false) writes without a BOM; Set-Content -Encoding utf8 adds one on Windows PowerShell 5.1.
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($skillMd, $text, $utf8NoBom)

    $firstBytes = [System.IO.File]::ReadAllBytes($skillMd)
    if ($firstBytes.Length -lt 3 -or $firstBytes[0] -ne 45 -or $firstBytes[1] -ne 45 -or $firstBytes[2] -ne 45) {
        throw "frontmatter delimiter is not the first bytes of $skillMd after the version bump"
    }
    Write-Output "skill version -> $SkillVersion : $Skill"
}

Write-Output "Release checklist:"
Write-Output "  1. tests/baseline/RESULTS.md updated for every SKILL.md change"
Write-Output "  2. independent reviewer run on the diff (see tests/review/PROMPT.md)"
Write-Output "     verdict recorded as 'review: ready to tag' in the commit or release notes"
Write-Output "  3. sanitize, encodings, syntax, selftest, verify-skills all pass"
Write-Output ""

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

git add -A
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) { throw "nothing to commit for v$Version" }

git commit -m "chore(release): v$Version"
if ($LASTEXITCODE -ne 0) { throw "git commit failed; not tagging" }

git tag "v$Version"
if ($LASTEXITCODE -ne 0) { throw "git tag failed" }

Write-Output ""
Write-Output "Tagged v$Version locally. Nothing was pushed."
Write-Output "Publish with:"
Write-Output "  git push origin main --tags"

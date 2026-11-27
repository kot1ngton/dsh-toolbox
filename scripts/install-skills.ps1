# Installs every skill in this repository into the user's DSH skills directory.
# The installed copy is generated: edits belong in the repository, then re-run this script.
param(
    [string]$Dest = (Join-Path $env:USERPROFILE ".dsh\skills")
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$src = Join-Path $root "skills"
if (-not (Test-Path $src)) { throw "skills/ not found at $src" }

New-Item -ItemType Directory -Force -Path $Dest | Out-Null
$count = 0

foreach ($dir in Get-ChildItem $src -Directory) {
    $skillMd = Join-Path $dir.FullName "SKILL.md"
    if (-not (Test-Path $skillMd)) {
        Write-Warning "skip $($dir.Name): no SKILL.md"
        continue
    }
    $target = Join-Path $Dest $dir.Name
    if (Test-Path $target) { Remove-Item $target -Recurse -Force }
    Copy-Item $dir.FullName $target -Recurse -Force
    Write-Output "installed: $($dir.Name) -> $target"
    $count++
}

Write-Output "done: $count skill(s) installed into $Dest"

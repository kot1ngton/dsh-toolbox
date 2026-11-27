# Compares installed skill copies with the repository by SHA256.
# Exit code 1 when anything is missing or stale.
param(
    [string]$Dest = (Join-Path $env:USERPROFILE ".dsh\skills")
)

$root = Split-Path $PSScriptRoot -Parent
$src = Join-Path $root "skills"
$bad = 0

foreach ($dir in Get-ChildItem $src -Directory) {
    $target = Join-Path $Dest $dir.Name
    $targetSkillMd = Join-Path $target "SKILL.md"
    if (-not (Test-Path $targetSkillMd)) {
        Write-Output "MISSING  $($dir.Name) (not installed)"
        $bad++
        continue
    }

    $stale = $false
    foreach ($file in Get-ChildItem $dir.FullName -Recurse -File) {
        $rel = $file.FullName.Substring($dir.FullName.Length).TrimStart('\')
        $installed = Join-Path $target $rel
        if (-not (Test-Path $installed)) {
            Write-Output "MISSING-FILE  $($dir.Name)/$rel"
            $stale = $true
            continue
        }
        $a = (Get-FileHash $file.FullName -Algorithm SHA256).Hash
        $b = (Get-FileHash $installed -Algorithm SHA256).Hash
        if ($a -ne $b) {
            Write-Output "STALE  $($dir.Name)/$rel"
            $stale = $true
        }
    }

    if ($stale) { $bad++ } else { Write-Output "OK  $($dir.Name)" }
}

if ($bad -gt 0) {
    Write-Output "verify: $bad skill(s) differ from the repository"
    exit 1
}
Write-Output "verify: all installed copies match the repository"
exit 0

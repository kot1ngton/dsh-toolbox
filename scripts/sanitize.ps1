# Scans repository files for data that must not be published.
# Exit code 1 when anything matches.
# ASCII-only on purpose: Windows PowerShell 5.1 misreads UTF-8 without a BOM.
$root = Split-Path $PSScriptRoot -Parent

$patterns = @(
    @{ name = "absolute local path"; pattern = '(?i)(?<![A-Za-z0-9_])[a-z]:\\(?:users|program|windows|appdata|deepseek|obsidian|progs|temp|tmp|projects)\b' },
    @{ name = "email address";         pattern = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' },
    @{ name = "github fine-grained token"; pattern = 'github_pat_[A-Za-z0-9_]+' },
    @{ name = "github classic token";      pattern = '\bghp_[A-Za-z0-9]{20,}' },
    @{ name = "AWS access key";        pattern = 'AKIA[0-9A-Z]{16}' },
    @{ name = "private key header";    pattern = 'BEGIN (RSA|OPENSSH|EC|PGP) PRIVATE KEY' },
    @{ name = "literal bearer token";  pattern = 'Bearer\s+[A-Za-z0-9._-]{20,}' }
)

# The current user name is not written into the file; it is read from the environment.
if ($env:USERNAME) {
    $patterns += @{ name = "current username"; pattern = '(?i)\b' + [regex]::Escape($env:USERNAME) + '\b' }
}

# This file's pattern-definition lines are excluded below; everything else is scanned.
# Addresses that are intentionally public.
$allowLine = 'users\.noreply\.github\.com'

$hits = 0
$files = Get-ChildItem $root -Recurse -File | Where-Object {
    $_.FullName -notmatch '\\\.git\\'
}

foreach ($file in $files) {
    $lines = Get-Content $file.FullName -ErrorAction SilentlyContinue
    if (-not $lines) { continue }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line -match $allowLine) { continue }
        # Pattern-definition lines in this script are not leaks.
        if ($file.Name -eq 'sanitize.ps1' -and $line -match '@\{\s*name\s*=') { continue }
        foreach ($p in $patterns) {
            if ($line -match $p.pattern) {
                $rel = $file.FullName.Substring($root.Length).TrimStart('\')
                Write-Output ("LEAK [{0}] {1}:{2}" -f $p.name, $rel, ($i + 1))
                $hits++
            }
        }
    }
}

if ($hits -gt 0) {
    Write-Output "sanitize: $hits potential leak(s) found"
    exit 1
}
Write-Output "sanitize: clean"
exit 0

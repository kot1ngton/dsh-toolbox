# Parses every PowerShell script in the repository and fails on syntax errors.
# This catches strings that break parsing (e.g. "$Skill:" parsed as a scoped variable)
# before they reach a release. ASCII-only (Windows PowerShell 5.1 trap).
$root = Split-Path $PSScriptRoot -Parent
$files = Get-ChildItem $root -Recurse -File -Filter *.ps1 | Where-Object {
    $_.FullName -notmatch '\\\.git\\'
}

$bad = 0
foreach ($file in $files) {
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        $rel = $file.FullName.Substring($root.Length).TrimStart('\')
        foreach ($e in $errors) {
            Write-Output ("SYNTAX {0}:{1} {2}" -f $rel, $e.Extent.StartLineNumber, $e.Message)
        }
        $bad++
    }
}

if ($bad -gt 0) {
    Write-Output "syntax: $bad script(s) have parse errors"
    exit 1
}
Write-Output "syntax: clean ($($files.Count) PowerShell script(s) parse)"
exit 0

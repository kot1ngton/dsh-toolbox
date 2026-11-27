# Fails when a PowerShell script contains non-ASCII bytes.
# Reason: Windows PowerShell 5.1 reads UTF-8 scripts without a BOM as ANSI, which
# corrupts non-ASCII literals and breaks parsing. Keep .ps1 files ASCII-only and
# use regex unicode escapes (\u0410) when non-Latin text is genuinely required.
$root = Split-Path $PSScriptRoot -Parent
$files = Get-ChildItem $root -Recurse -File -Filter *.ps1 | Where-Object {
    $_.FullName -notmatch '\\\.git\\'
}

$bad = 0
foreach ($file in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    $line = 1
    $badLines = New-Object System.Collections.Generic.List[int]
    foreach ($b in $bytes) {
        if ($b -eq 10) { $line++ }
        elseif ($b -gt 127) { $badLines.Add($line) }
    }
    if ($badLines.Count -gt 0) {
        $rel = $file.FullName.Substring($root.Length).TrimStart('\')
        $lines = ($badLines | Select-Object -Unique) -join ','
        Write-Output "NON-ASCII $rel (lines: $lines)"
        $bad++
    }
}

if ($bad -gt 0) {
    Write-Output "encodings: $bad PowerShell script(s) contain non-ASCII bytes"
    exit 1
}
Write-Output "encodings: clean ($($files.Count) PowerShell script(s) are ASCII)"
exit 0

# Vault health checker for Obsidian vaults.
# Reports: broken wikilinks, invalid frontmatter, notes unreachable from the index, orphans,
# duplicate names, stale 'verified' dates, and convention warnings (path links, created, type).
param(
    [Parameter(Mandatory = $true)][string]$Vault,
    [string]$IndexNote = '',
    [int]$MaxAgeDays = 90,
    [string]$Exclude = '',
    [string]$AllowedTypes = 'index,reference,registry,guide,log,ideas,checklist',
    [switch]$Json,
    [switch]$Facts,
    [string]$SkillsDir = (Join-Path $env:USERPROFILE '.dsh\skills'),
    [string]$AgentsFile = (Join-Path $env:USERPROFILE '.dsh\AGENTS.md'),
    [string]$Repo = '',
    [int]$BundledSkills = 8
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $Vault)) { throw "Vault not found: $Vault" }
$Vault = (Resolve-Path $Vault).Path

$skipDirs = @('.obsidian', '.git', '.trash', '_backup', 'node_modules')
$notes = Get-ChildItem $Vault -Recurse -File -Filter *.md | Where-Object {
    $rel = $_.FullName.Substring($Vault.Length)
    $skip = $false
    foreach ($d in $skipDirs) { if ($rel -match "\\$([regex]::Escape($d))\\") { $skip = $true } }
    if ($Exclude -and $rel -match $Exclude) { $skip = $true }
    -not $skip
}

$byName = @{}
foreach ($n in $notes) {
    if (-not $byName.ContainsKey($n.BaseName)) { $byName[$n.BaseName] = @() }
    $byName[$n.BaseName] += $n
}
$duplicates = @($byName.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 } | ForEach-Object { $_.Key })

function Get-Frontmatter([string]$raw) {
    if ($raw -notmatch '^---\r?\n') { return $null }
    $end = $raw.IndexOf("`n---", 3)
    if ($end -lt 1) { return $null }
    return $raw.Substring(3, $end - 3)
}

function Get-TextWithoutCode([string]$text) {
    $lines = $text -split "`r?`n"
    $out = New-Object System.Collections.Generic.List[string]
    $inFence = $false
    $fenceLen = 0
    foreach ($line in $lines) {
        if ($line -match '^\s*(`{3,})') {
            $len = $Matches[1].Length
            if (-not $inFence) { $inFence = $true; $fenceLen = $len; continue }
            elseif ($len -ge $fenceLen) { $inFence = $false; $fenceLen = 0; continue }
        }
        if (-not $inFence) { $out.Add($line) }
    }
    $text = ($out -join "`n")
    return [regex]::Replace($text, '`[^`]*`', '')
}

function Get-LinkTargets([string]$text) {
    $clean = Get-TextWithoutCode $text
    $result = @()
    foreach ($m in [regex]::Matches($clean, '\[\[([^\]\|#]+)(?:[#|][^\]]*)?\]\]')) {
        $target = $m.Groups[1].Value.Trim()
        if ($target) { $result += $target }
    }
    return $result
}

$broken = @(); $frontmatterBad = @(); $frontmatterWarn = @(); $stale = @(); $typeWarn = @()
$linkWarn = @(); $indexTypeNotes = @()
$outgoing = @{}; $incoming = @{}

foreach ($n in $notes) {
    $rel = $n.FullName.Substring($Vault.Length).TrimStart('\')
    $raw = Get-Content $n.FullName -Raw -Encoding UTF8
    $fm = Get-Frontmatter $raw

    if ($null -eq $fm) {
        $frontmatterBad += "$rel (no frontmatter)"
    } else {
        foreach ($key in @('type', 'status', 'updated')) {
            if ($fm -notmatch "(?m)^$key\s*:") { $frontmatterBad += "$rel (missing '$key')" }
        }
        if ($fm -notmatch '(?m)^created\s*:') { $frontmatterWarn += "$rel (missing 'created')" }
        $tm = [regex]::Match($fm, '(?m)^type\s*:\s*([A-Za-z_-]+)')
        if ($tm.Success) {
            if ($tm.Groups[1].Value -eq 'index') { $indexTypeNotes += $rel }
            $allowed = $AllowedTypes -split ',' | ForEach-Object { $_.Trim() }
            if ($AllowedTypes -and $allowed -notcontains $tm.Groups[1].Value) {
                $typeWarn += "$rel (type: $($tm.Groups[1].Value))"
            }
        }
        $vm = [regex]::Match($fm, '(?m)^verified\s*:\s*(\d{4}-\d{2}-\d{2})')
        if ($vm.Success) {
            $dt = [datetime]::ParseExact($vm.Groups[1].Value, 'yyyy-MM-dd', $null)
            if (((Get-Date) - $dt).TotalDays -gt $MaxAgeDays) { $stale += "$rel (verified $($vm.Groups[1].Value))" }
        }
    }

    $outgoing[$rel] = @()
    foreach ($t in @(Get-LinkTargets $raw)) {
        $path = $t.TrimEnd('\', '/')
        $leaf = ($path -split '[/\\]')[-1]
        if (-not $byName.ContainsKey($leaf)) { $broken += "$rel -> [[$t]]"; continue }
        if ($path -match '[/\\]') { $linkWarn += "$rel -> [[$t]] (path link; breaks on folder rename)" }
        $resolved = $byName[$leaf][0].FullName.Substring($Vault.Length).TrimStart('\')
        $outgoing[$rel] += $resolved
        if (-not $incoming.ContainsKey($leaf)) { $incoming[$leaf] = @() }
        $incoming[$leaf] += $rel
    }
}

# Index: explicit name, else frontmatter type: index, else first note named "00 *".
$indexFile = $null
if ($IndexNote) { $indexFile = $notes | Where-Object { $_.BaseName -eq $IndexNote } | Select-Object -First 1 }
if (-not $indexFile) {
    foreach ($cand in $notes) {
        $fm = Get-Frontmatter (Get-Content $cand.FullName -Raw -Encoding UTF8)
        if ($fm -and $fm -match '(?m)^type\s*:\s*index\s*$') { $indexFile = $cand; break }
    }
}
if (-not $indexFile) { $indexFile = $notes | Where-Object { $_.BaseName -like '00 *' } | Select-Object -First 1 }

$indexWarn = @()
if ($indexTypeNotes.Count -gt 1) {
    $indexWarn += "multiple notes declare type: index (auto-detection is order-dependent): " + ($indexTypeNotes -join ', ')
}

$indexRel = if ($indexFile) { $indexFile.FullName.Substring($Vault.Length).TrimStart('\') } else { $null }
$unreachable = @()
if (-not $indexFile) {
    $unreachable = @("no index note found (pass -IndexNote or set frontmatter type: index)")
} else {
    $seen = @{}; $queue = New-Object System.Collections.Queue
    $queue.Enqueue($indexRel); $seen[$indexRel] = $true
    while ($queue.Count -gt 0) {
        $cur = $queue.Dequeue()
        foreach ($next in @($outgoing[$cur])) {
            if ($next -and -not $seen.ContainsKey($next)) { $seen[$next] = $true; $queue.Enqueue($next) }
        }
    }
    foreach ($n in $notes) {
        $rel = $n.FullName.Substring($Vault.Length).TrimStart('\')
        if ($rel -ne $indexRel -and -not $seen.ContainsKey($rel)) { $unreachable += $rel }
    }
}

$orphans = @()
if ($indexFile) {
    foreach ($n in $notes) {
        $rel = $n.FullName.Substring($Vault.Length).TrimStart('\')
        if ($rel -eq $indexRel) { continue }
        $links = @($incoming[$n.BaseName] | Where-Object { $_ -and $_ -ne $rel })
        if ($links.Count -eq 0) { $orphans += $rel }
    }
}

# Derived facts: compare numbers written in notes with the actual environment.
$factsMismatch = @()
if ($Facts) {
    $skillCount = if (Test-Path $SkillsDir) { @(Get-ChildItem $SkillsDir -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') }).Count } else { 0 }
    $agentsBytes = if (Test-Path $AgentsFile) { (Get-Item $AgentsFile).Length } else { 0 }
    $agentsLines = if (Test-Path $AgentsFile) { @(Get-Content $AgentsFile).Count } else { 0 }
    $agentsSections = if (Test-Path $AgentsFile) { @(Select-String -Path $AgentsFile -Pattern '^## ').Count } else { 0 }
    $commits = $null
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($Repo -and $gitCmd -and (Test-Path (Join-Path $Repo '.git'))) {
        $commits = [int](& $gitCmd.Source -C $Repo rev-list --count HEAD 2>$null)
    }

    foreach ($n in $notes) {
        $rel = $n.FullName.Substring($Vault.Length).TrimStart('\')
        $text = Get-Content $n.FullName -Raw -Encoding UTF8

        foreach ($m in [regex]::Matches($text, '\u041A\u0430\u0442\u0430\u043B\u043E\u0433 \u043D\u0430 [^:\r\n]+:\s*\*\*(\d+)\s+\u0437\u0430\u043F\u0438\u0441')) {
            $claimed = [int]$m.Groups[1].Value
            $actual = $skillCount + $BundledSkills
            if ($claimed -ne $actual) { $factsMismatch += ('{0}: catalog claimed {1}, actual {2}' -f $rel, $claimed, $actual) }
        }
        foreach ($m in [regex]::Matches($text, '\u041F\u043E\u043B\u044C\u0437\u043E\u0432\u0430\u0442\u0435\u043B\u044C\u0441\u043A\u0438\u0435 \((\d+)\)')) {
            $claimed = [int]$m.Groups[1].Value
            if ($claimed -ne $skillCount) { $factsMismatch += ('{0}: user skills claimed {1}, actual {2}' -f $rel, $claimed, $skillCount) }
        }
        foreach ($m in [regex]::Matches($text, '(\d[\d\s]*)\s+\u0431\u0430\u0439\u0442(?:\u0430)?,\s*(\d+)\s+\u0441\u0442\u0440\u043E\u043A,\s*(\d+)\s+\u0440\u0430\u0437\u0434\u0435\u043B\u0430')) {
            $cb = [int](($m.Groups[1].Value) -replace '\s', '')
            $cl = [int]$m.Groups[2].Value
            $cs = [int]$m.Groups[3].Value
            if ($cb -ne $agentsBytes -or $cl -ne $agentsLines -or $cs -ne $agentsSections) {
                $factsMismatch += ('{0}: AGENTS claimed {1}B/{2} lines/{3} sections, actual {4}B/{5} lines/{6} sections' -f $rel, $cb, $cl, $cs, $agentsBytes, $agentsLines, $agentsSections)
            }
        }
        if ($Repo -and $null -ne $commits) {
            foreach ($m in [regex]::Matches($text, '(\d+)\s+(?:\u043B\u043E\u043A\u0430\u043B\u044C\u043D\u044B\u0445\s+)?\u043A\u043E\u043C\u043C\u0438\u0442')) {
                $claimed = [int]$m.Groups[1].Value
                if ($claimed -ne $commits) { $factsMismatch += ('{0}: commits claimed {1}, actual {2}' -f $rel, $claimed, $commits) }
            }
        }
    }
}

$report = [ordered]@{
    vault           = $Vault
    notes           = $notes.Count
    indexNote       = $indexRel
    brokenLinks     = @($broken)
    frontmatter     = @($frontmatterBad)
    frontmatterWarn = @($frontmatterWarn)
    typeWarn        = @($typeWarn)
    linkWarn        = @($linkWarn)
    indexWarn       = @($indexWarn)
    unreachable     = @($unreachable)
    orphans         = @($orphans)
    duplicates      = @($duplicates)
    staleVerified   = @($stale)
    factsMismatch   = @($factsMismatch)
}

if ($Json) {
    $report | ConvertTo-Json -Depth 4
} else {
    Write-Output "vault: $($report.vault) | notes: $($report.notes) | index: $($report.indexNote)"
    foreach ($section in @('brokenLinks', 'frontmatter', 'unreachable', 'duplicates', 'staleVerified', 'orphans', 'frontmatterWarn', 'typeWarn', 'linkWarn', 'indexWarn', 'factsMismatch')) {
        $items = $report[$section]
        if ($items.Count -gt 0) {
            Write-Output ""
            Write-Output "[$section] $($items.Count)"
            $items | Select-Object -First 50 | ForEach-Object { Write-Output "  - $_" }
        }
    }
}

$fatal = ($broken.Count -gt 0) -or ($frontmatterBad.Count -gt 0)
if ($fatal) { exit 1 }
exit 0

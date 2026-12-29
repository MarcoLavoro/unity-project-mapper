# pmap hook (WARN-ONLY): checks that pmap/ stays modular, indexed and token-efficient.
# ALWAYS exits 0. Two modes, same limits:
#   default       -> SessionStart: checks the whole pmap/ -> PMAP BLOATED warning.
#   -TouchedFile  -> PostToolUse on Edit/Write: checks ONLY the file just written (path read from
#                    the JSON on stdin) -> PMAP OVERSIZE warning. Under the limit: silence.
#                    If the file written is an end-of-task one (STATUS, CHANGELOG, lessons,
#                    quick-lookup) and INDEX still has incomplete structural topics -> PMAP COVERAGE.
#
# Why on write: whoever writes already has the file in context, so pruning is cheap there. Waiting
# for the next start means re-reading the bloated file on purpose and interrupting the user to ask.
# SessionStart is the safety net: writes from the shell (PostToolUse does not see them), files
# already bloated, old layout.
#
# Why at session start and not at the end: at the end the warning comes when the bloated files have
# already been read all session long (cost paid) and the context is full, so pruning costs the most.
# At the start the context is empty: you prune before paying.
#
# Why CHARACTERS and not lines: the token cost follows characters. A file of 250 lines of 170 chars
# weighs as much as one of 700 short lines, and slips past a limit counted in lines.
#
# No pmap/ but PROJECT_MAP.md/PROJECT_STATUS.md present (pre-pmap layout) -> PMAP LEGACY -> migration.
#
# PMAP UNINDEXED (start only): files in map/ with no row in the INDEX.md routing. A topic the index
# does not mention will never be opened: written, but lost. Fixed without asking.
#
# PMAP COVERAGE (on write): measured on 14 projects, in Progressive mode the map grew almost only in
# lessons and quick-lookup, while architecture, entry points and models stayed partial for weeks.
# The "do Grow" rule in prose did not fire. Here it fires by itself at the right moment: when the
# notebook is being written at the end of a task, the code just read is still in context and moving
# it into its own topic costs almost nothing. At most one warning every $CoverageCooldownMin.
#
# This file is IDENTICAL in project-mapper and unity-project-mapper: the skill name quoted in the
# warnings comes from the folder the script is installed in, it is not written by hand.
#
# PMAP BLOATED does NOT authorize housekeeping: the skill must ASK the user whether to do it now or
# postpone it and go on with the task (open refactor, hotfix, pmap with uncommitted changes).
# PMAP OVERSIZE instead is fixed right away without asking: it only concerns the file just written.
#
# Map language: the checks read file names, coverage markers and dates, never headings or prose, so
# they work the same on maps written in any language.
#
# Use in the PROJECT's .claude/settings.local.json:
#   "SessionStart": [{ "hooks": [{ "type": "command",
#     "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"<PATH>/housekeeping-check.ps1\"" }]}]
#   PostToolUse: same command + -TouchedFile (full block in pmap-guard-hook.json).
# Installation, consent and portability -> references/hook-setup.md.
#
# Runs on Windows PowerShell 5.1. On macOS/Linux, and wherever bash is available, use the twin
# housekeeping-check.sh: same limits, same warnings. If you change a limit or a text here, change
# it there too.
#
# -DraftsDir (OPT-IN, empty = off): project folder holding drafts to be sent (requests to the team,
# mail, tickets). When set, at start it reports STALE DRAFTS for files older than -DraftsMaxHours.
# Example: ... -File "<PATH>/housekeeping-check.ps1" -DraftsDir "drafts"

param(
    [string]$DraftsDir = '',
    [int]$DraftsMaxHours = 48,
    [switch]$TouchedFile
)

$ErrorActionPreference = 'SilentlyContinue'

# EDITABLE: limits in characters (~4 chars = 1 token). These are the authoritative values: the
# numbers quoted in SKILL.md and in the protocols are reminders, realign them if you change any.
$IndexMaxChars     = 4000    # INDEX.md: read every session -> the tightest
$StatusMaxChars    = 3000    # STATUS.md: current task only
$TopicMaxChars     = 6000    # each map/*.md: beyond -> split the topic into sub-topics
$ChangelogMaxChars = 20000   # CHANGELOG.md: live window, then archive
$LongLineChars     = 300     # a line longer than this = paragraph -> rewrite as `file:line` + summary

# EDITABLE: coverage warning.
$CoverageCooldownMin = 30    # minimum minutes between two PMAP COVERAGE in the same session
$CoverageMaxListed   = 6     # most topics listed (first the never explored, then the oldest)
# Topics that grow by accumulation: "partial" by nature, they do not count as incomplete...
$AccumulationTopics  = '(?i)lesson|lookup|not[ -]touch|gotcha'
# ...and writing to them is the end-of-task signal that starts the check (with STATUS and CHANGELOG).
$EndOfTaskFiles = '(?i)^(STATUS\.md|CHANGELOG\.md|map/.*(lesson|lookup).*)$'

$root = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { (Get-Location).Path }

# Skill to quote in the warnings = folder holding assets/ (project-mapper or unity-project-mapper).
$skillDir = Split-Path $PSScriptRoot -Parent
$skill = Split-Path $skillDir -Leaf
if ($skill -notlike '*project-mapper') { $skill = 'project-mapper' }

# Pointer to the reference to open: absolute path if the script runs from the skill folder (so only
# that file gets opened, without loading SKILL.md), otherwise skill name + relative path.
function Get-RefPointer([string]$File) {
    $f = Join-Path (Join-Path $skillDir 'references') $File
    if (Test-Path $f) { return $f.Replace('\', '/') }
    return $skill + ', references/' + $File
}

# pmap lives in pmap/, .claude/pmap or .opencode/pmap (OpenCode variant) depending on how it was
# installed: it is found automatically.
# If more than one exists, the one with the most recent INDEX.md wins, as the skill does.
$candidates = @("$root/.claude/pmap", "$root/.opencode/pmap", "$root/pmap") | Where-Object { Test-Path $_ }
$pmap = $candidates | Sort-Object { $i = Get-Item (Join-Path $_ 'INDEX.md'); if ($i) { $i.LastWriteTime } else { [datetime]::MinValue } } -Descending | Select-Object -First 1

# Character limit of a pmap file (name relative to pmap/, '/' slashes). $null = no limit
# (archives, decisions/): those are never read whole.
function Get-PmapLimit([string]$Name) {
    switch -Wildcard ($Name) {
        'INDEX.md'     { return $IndexMaxChars }
        'STATUS.md'    { return $StatusMaxChars }
        'CHANGELOG.md' { return $ChangelogMaxChars }
        'map/*.md'     { return $TopicMaxChars }
    }
    return $null
}

# Measures a pmap file. Over = text "name(size>limit)" or $null; LongLines = number of paragraph lines.
# Returns $null if the file has no limit or does not exist.
function Measure-PmapFile([string]$Name) {
    $limit = Get-PmapLimit $Name
    $f = Join-Path $pmap $Name
    if (-not $limit -or -not (Test-Path $f)) { return $null }
    $text = Get-Content $f -Raw -Encoding UTF8
    $size = $text.Length
    $over = if ($size -gt $limit) { '{0}({1}c>{2})' -f $Name, $size, $limit } else { $null }
    # The CHANGELOG is append-only and never read whole: its shape is ruled by the template.
    $long = if ($Name -eq 'CHANGELOG.md') { 0 } else { @($text -split "`n" | Where-Object { $_.Length -gt $LongLineChars }).Count }
    return [pscustomobject]@{ Over = $over; LongLines = $long }
}

# Injects text into the context through additionalContext. ConvertTo-Json does the escaping: never
# build the JSON by hand by joining strings.
# The JSON goes out as UTF-8 bytes written straight to stdout: through Write-Output it would use the
# console codepage, and an accented letter (in a topic name, or in the user folder of the reference
# pointer) would reach the reader corrupted.
function Write-HookContext([string]$EventName, [string]$Text) {
    $payload = @{ hookSpecificOutput = @{ hookEventName = $EventName; additionalContext = $Text } }
    $json = $payload | ConvertTo-Json -Compress -Depth 4
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($json + "`n")
    $stdout = [Console]::OpenStandardOutput()
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
}

# Structural topics that INDEX marks as unexplored or partial, as ASCII text ready for the warning:
# "map/5-domain-models.md (unexplored)". Never explored first, then partial ones from the oldest.
function Get-IncompleteTopics {
    $white  = [string][char]0x2B1C                 # white square  = unexplored
    $yellow = [char]::ConvertFromUtf32(0x1F7E1)    # yellow circle = partial
    $found = foreach ($row in (Get-Content (Join-Path $pmap 'INDEX.md') -Encoding UTF8)) {
        if (-not $row.TrimStart().StartsWith('|') -or $row -match $AccumulationTopics) { continue }
        $cells = $row.Trim().Trim('|').Split('|')
        if ($cells.Count -lt 3) { continue }
        $cov = $cells[$cells.Count - 1]
        $rank = if ($cov.Contains($white)) { 0 } elseif ($cov.Contains($yellow)) { 1 } else { continue }
        $date = if ($cov -match '\d{4}-\d{2}-\d{2}') { $Matches[0] } else { '' }
        $file = $cells[$cells.Count - 2].Trim().Trim('`')
        $state = if ($rank -eq 0) { 'unexplored' } elseif ($date) { 'partial ' + $date } else { 'partial, no date' }
        [pscustomobject]@{ Rank = $rank; Date = $date; Text = ('{0} ({1})' -f $file, $state) }
    }
    return @($found | Sort-Object Rank, Date | ForEach-Object { $_.Text })
}

# PMAP COVERAGE warning, or $null when not needed: no incomplete topic, or already given recently in
# this session (flag file in the temp folder, one per session).
function Get-CoverageNudge([string]$SessionId) {
    $topics = Get-IncompleteTopics
    if ($topics.Count -eq 0) { return $null }
    if (-not $SessionId) { $SessionId = Get-Date -Format 'yyyyMMdd' }
    $flag = Join-Path ([System.IO.Path]::GetTempPath()) ('pmap-coverage-' + ($SessionId -replace '[^\w-]', '') + '.flag')
    $last = Get-Item $flag
    if ($last -and $last.LastWriteTime -gt (Get-Date).AddMinutes(-$CoverageCooldownMin)) { return $null }
    Set-Content -Path $flag -Value '' -Encoding ASCII
    $list = ($topics | Select-Object -First $CoverageMaxListed) -join ', '
    if ($topics.Count -gt $CoverageMaxListed) { $list += (' +{0} more' -f ($topics.Count - $CoverageMaxListed)) }
    return 'PMAP COVERAGE: incomplete structural topics: ' + $list + ' -> if in this task you read or changed code belonging to one of them, write what you already have in context into its file NOW (file:line + one line) instead of into lessons/quick-lookup, then update marker and date in INDEX.md. Without asking. None touched: ignore, do not explore on purpose. If you are closing the session (handoff, context running out): do not write into the topics, note the touched ones in STATUS.archive.md, Grow section. How: ' + (Get-RefPointer 'grow.md')
}

if ($TouchedFile) {
    if (-not $pmap) { exit 0 }
    # stdin read as explicit UTF-8: the console codepage would break accented paths.
    $reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding($false)))
    $hookInput = $reader.ReadToEnd() | ConvertFrom-Json
    $path = $hookInput.tool_input.file_path
    if (-not $path) { exit 0 }

    $base = [System.IO.Path]::GetFullPath($pmap).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    $full = [System.IO.Path]::GetFullPath($path)
    if (-not $full.StartsWith($base, [System.StringComparison]::OrdinalIgnoreCase)) { exit 0 }
    $name = $full.Substring($base.Length).Replace('\', '/')

    $notes = @()
    $m = Measure-PmapFile $name
    if ($m -and ($m.Over -or $m.LongLines -gt 0)) {
        $parts = @()
        if ($m.Over)              { $parts += 'over the limit ' + $m.Over }
        if ($m.LongLines -gt 0)   { $parts += ('{0}: {1} paragraph lines >{2}c' -f $name, $m.LongLines, $LongLineChars) }
        $notes += 'PMAP OVERSIZE: ' + ($parts -join ' ; ') + ' -> once your edits to this file are done, bring it back under the limit NOW, without asking and without touching other bloated files. Nothing gets lost: it is moved. How (only the "On write" section and the one for that file): ' + (Get-RefPointer 'housekeeping-protocol.md')
    }
    if ($name -match $EndOfTaskFiles) {
        $nudge = Get-CoverageNudge $hookInput.session_id
        if ($nudge) { $notes += $nudge }
    }
    if ($notes.Count -gt 0) { Write-HookContext 'PostToolUse' ($notes -join ' | ') }
    exit 0
}

$warn = @()

if ($pmap) {
    $names = @('INDEX.md', 'STATUS.md', 'CHANGELOG.md')
    Get-ChildItem (Join-Path $pmap 'map') -Filter '*.md' -File | ForEach-Object { $names += "map/$($_.Name)" }

    $over = @()
    $longLines = @()
    foreach ($name in $names) {
        $m = Measure-PmapFile $name
        if (-not $m) { continue }
        if ($m.Over) { $over += $m.Over }
        if ($m.LongLines -gt 0) { $longLines += ('{0}({1})' -f $name, $m.LongLines) }
    }

    # Old layout: monolithic MAP.md or STATUS-NOW/REF split -> to migrate to the modular layout.
    $legacy = @('MAP.md', 'STATUS-NOW.md', 'STATUS-REF.md') | Where-Object { Test-Path (Join-Path $pmap $_) }

    if ($over -or $longLines -or $legacy) {
        $parts = @()
        if ($over)      { $parts += 'over the limit: ' + ($over -join ' ') }
        if ($longLines) { $parts += ('paragraph lines >{0}c: ' -f $LongLineChars) + ($longLines -join ' ') }
        if ($legacy)    { $parts += 'old layout to split: ' + ($legacy -join ' ') + ' (topics -> map/N-topic.md; STATUS -> current task only + STATUS.archive.md)' }
        $warn += 'PMAP BLOATED: ' + ($parts -join ' ; ') + ' -> BEFORE carrying out the user''s instruction: present the points above and ASK whether to do HOUSEKEEPING now (' + (Get-RefPointer 'housekeeping-protocol.md') + ') or postpone it and go on with the task. Do not decide on your own, do not start silently. If postponed: do not bring it up again every turn.'
    }

    # Files in map/ the routing does not mention: whoever reads INDEX will never know to open them.
    $indexText = Get-Content (Join-Path $pmap 'INDEX.md') -Raw -Encoding UTF8
    if ($indexText) {
        $orphans = @($names | Where-Object { $_ -like 'map/*' -and $indexText.IndexOf($_, [System.StringComparison]::OrdinalIgnoreCase) -lt 0 })
        if ($orphans) {
            $warn += 'PMAP UNINDEXED: no row in the INDEX.md routing for: ' + ($orphans -join ' ') + ' -> add the row (topic, file, coverage with the date) at the first write in pmap/, without asking. This is not housekeeping.'
        }
    }
}
else {
    # No pmap/ but a map from the pre-pmap version (monolithic PROJECT_MAP.md, or + PROJECT_STATUS.md):
    # without this warning the migration would start only if the user remembered it.
    $legacyFiles = foreach ($dir in @($root, "$root/.claude", "$root/.opencode")) {
        foreach ($name in @('PROJECT_MAP.md', 'PROJECT_STATUS.md')) {
            $f = Join-Path $dir $name
            if (Test-Path $f) { $f.Substring($root.Length).TrimStart('\', '/').Replace('\', '/') }
        }
    }
    if ($legacyFiles) {
        $warn += 'PMAP LEGACY: ' + (@($legacyFiles) -join ' ') + ' without pmap/ -> BEFORE carrying out the user''s instruction: ASK whether to migrate to the pmap/ layout now (skill ' + $skill + '-setup, references/reconfigure-protocol.md, Migration section + F) or postpone it and go on with the task. Do not decide on your own. If postponed: do not bring it up again every turn.'
    }
}

# The PMAP COVERAGE flag files of finished sessions are no longer needed (pmap-copertura-* = files
# left by the earlier Italian version).
Get-ChildItem ([System.IO.Path]::GetTempPath()) -Filter 'pmap-co*.flag' -File |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-2) } | Remove-Item -Force

# OPT-IN (-DraftsDir): a draft never sent is not work in progress, it is lost work: send it or drop
# it. Without -DraftsDir the check does not exist (Join-Path with '' would give the project root).
if ($DraftsDir) {
    $drafts = Join-Path $root $DraftsDir
    if (Test-Path $drafts -PathType Container) {
        $limit = (Get-Date).AddHours(-$DraftsMaxHours)
        $old = Get-ChildItem $drafts -Recurse -File | Where-Object { $_.LastWriteTime -lt $limit } | Sort-Object Name
        if ($old) {
            $warn += ('STALE DRAFTS for over {0}h in {1}/: {2} -> send or drop' -f $DraftsMaxHours, $DraftsDir, (($old | Select-Object -First 5 | ForEach-Object { $_.Name }) -join ', '))
        }
    }
}

if ($warn.Count -gt 0) { Write-HookContext 'SessionStart' ($warn -join ' | ') }
exit 0

# preflight-play.ps1 -- environment check before a Unity Play (Claude Code PreToolUse hook).
#
# WHAT IT CHECKS. Three environment conditions that, when wrong, make you read the result of a Play
# as a defect in the code:
#   a) PROJECT   is the editor working on THIS copy of the project?  (last "WorkingDir:" line of Editor.log)
#   b) ASSEMBLY  were the scripts recompiled after the last change to a .cs?
#   c) SCENE     is the open scene the expected one?                 (judged only with -ExpectedScene)
#
# HOW IT SPEAKS. The plain text a PreToolUse writes to stdout does NOT reach the model. The script
# therefore prints the JSON Claude Code expects,
#   {"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"[preflight Play] ..."}}
# which the model receives together with the result of the Play. Nothing to report -> no output.
# It ALWAYS exits with 0, even if a check breaks: a faulty preflight must not prevent the Play.
#
# WHY A WARNING AND NOT A BLOCK. In a folder with several copies of the same project it can be
# legitimate to work on the other one on purpose. The value here is not the block: it is to disprove
# a false premise ("I am testing the copy I changed") at the very moment it arises.
#
# TURNING IT INTO A BLOCK (after a period with no false positives): add -Block to the hook command.
# The same message comes out as "permissionDecision":"deny" + "permissionDecisionReason" and Claude Code
# does not run the Play until the environment is in order. Just changing the exit code to 2 is not enough:
# with exit 2 the model reads stderr, and this script writes to stdout.
#
# INSTALLATION. In the PROJECT's .claude/settings.local.json (absolute path = specific to the machine):
#   "PreToolUse": [{ "matcher": "mcp__unity-mcp__Unity_ManageEditor",
#     "hooks": [{ "type": "command",
#       "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"<PATH>/preflight-play.ps1\" -ExpectedScene \"Assets/Scenes/Main.unity\"" }]}]
# The matcher is the full name of the tool: mcp__<MCP server name>__<tool>. If the Unity server is
# registered under another name, or gives the Play command with another tool, adapt the matcher
# (references/mcp-extraction.md, section "Which Unity MCP server"): with no match the hook never fires.
# The script recognises the Play from the tool_input.Action = "Play" field of the hook input.
#
# PARAMETERS
#   -ExpectedScene  scene usually tested (e.g. Assets/Scenes/Main.unity). Empty = the open scene
#                   is only reported, and only if there is already another warning.
#   -Block          denies the Play instead of warning (see above).
#   -Plain          manual use, outside the hooks: does not read stdin, always checks, prints one line of text.
#   -ProjectRoot    root of the Unity project, if it is not the folder the session starts from.
#   -EditorLog      path of Editor.log, if it is not the operating system's standard one:
#                   Windows %LOCALAPPDATA%\Unity\Editor\Editor.log | macOS ~/Library/Logs/Unity/Editor.log
#                   | Linux ~/.config/unity3d/Editor.log
#
# PORTABILITY. Written for Windows PowerShell 5.1 and for PowerShell 7 (pwsh) on Windows, macOS and Linux;
# on macOS/Linux the hook command starts with "pwsh" instead of "powershell".
#
# STATED LIMITS. The "WorkingDir:" line of Editor.log and Library/LastSceneManagerSetup.txt are
# undocumented Unity internals: if their format changes the related check stays silent, it does not misjudge.
#
# ASCII-only source on purpose: Windows PowerShell 5.1 reads files without a BOM in the ANSI codepage.

param(
    [string]$ExpectedScene = '',
    [string]$ProjectRoot = '',
    [string]$EditorLog = '',
    [switch]$Block,
    [switch]$Plain
)

$ErrorActionPreference = 'Stop'

# stdout written as UTF-8 bytes: the console encoding (OEM on Windows) does not come into play.
function Write-Utf8Line([string]$Text) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text + "`n")
    $out = [Console]::OpenStandardOutput()
    $out.Write($bytes, 0, $bytes.Length)
    $out.Flush()
}

function Send-Result([string]$Message, [bool]$MayBlock) {
    if ($Plain) { Write-Utf8Line $Message; return }
    $specific = [ordered]@{ hookEventName = 'PreToolUse' }
    if ($Block -and $MayBlock) {
        $specific['permissionDecision'] = 'deny'
        $specific['permissionDecisionReason'] = $Message
    } else {
        $specific['additionalContext'] = $Message
    }
    $json = ([ordered]@{ hookSpecificOutput = $specific }) | ConvertTo-Json -Compress -Depth 4
    # Non-ASCII characters (scene names, folders) as \uXXXX: valid JSON whatever the console.
    $json = [regex]::Replace($json, '[^\x20-\x7E]', [System.Text.RegularExpressions.MatchEvaluator] {
            param($m) '\u{0:x4}' -f [int][char]$m.Value })
    Write-Utf8Line $json
}

function Get-NormalPath([string]$Path) {
    if (-not $Path) { return '' }
    return ($Path -replace '\\', '/').Trim().TrimEnd('/').ToLowerInvariant()
}

try {
    # --- 1. Is it a Play? The matcher catches every ManageEditor action: only Play matters here.
    $hookCwd = ''
    if (-not $Plain) {
        $raw = ''
        if ([Console]::IsInputRedirected) {
            $reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), [System.Text.Encoding]::UTF8)
            $raw = $reader.ReadToEnd()
        }
        if (-not "$raw".Trim()) { exit 0 }
        $hookInput = $raw | ConvertFrom-Json
        if ("$($hookInput.tool_input.Action)" -ne 'Play') { exit 0 }
        $hookCwd = "$($hookInput.cwd)"
    }

    # --- 2. Root of the Unity project
    $root = $null
    foreach ($candidate in @($ProjectRoot, $env:CLAUDE_PROJECT_DIR, $hookCwd, (Get-Location).Path)) {
        if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'ProjectSettings/ProjectVersion.txt'))) {
            $root = (Resolve-Path -LiteralPath $candidate).Path
            break
        }
    }
    if (-not $root) {
        # Configuration error, not an environment one: it must be said (a silent preflight looks like a go-ahead),
        # but it never blocks.
        Send-Result '[preflight Play] NOT RUN: no Unity project (ProjectSettings/ProjectVersion.txt) in the session folder. Add -ProjectRoot "<project root>" to the hook command.' $false
        exit 0
    }

    $warn = New-Object System.Collections.Generic.List[string]

    # --- a) Is the editor instance about to run open on the copy we changed?
    # Editor.log is read FROM THE TAIL: the first occurrences of "WorkingDir:" are old sessions and
    # give the opposite of the right answer. The last one counts.
    try {
        if (-not $EditorLog) {
            if ($env:LOCALAPPDATA) { $EditorLog = Join-Path $env:LOCALAPPDATA 'Unity/Editor/Editor.log' }
            elseif ($IsMacOS) { $EditorLog = Join-Path $HOME 'Library/Logs/Unity/Editor.log' }
            elseif ($IsLinux) { $EditorLog = Join-Path $HOME '.config/unity3d/Editor.log' }
        }
        if ($EditorLog -and (Test-Path -LiteralPath $EditorLog)) {
            $hit = Get-Content -LiteralPath $EditorLog -Tail 20000 -Encoding UTF8 |
                Select-String -Pattern '^\s*WorkingDir:' | Select-Object -Last 1
            if (-not $hit) {
                $hit = Select-String -LiteralPath $EditorLog -Pattern '^\s*WorkingDir:' -Encoding UTF8 | Select-Object -Last 1
            }
            if ($hit) {
                $open = ($hit.Line -replace '^\s*WorkingDir:\s*', '').Trim()
                if ($open -and (Get-NormalPath $open) -ne (Get-NormalPath $root)) {
                    # Editor.log only tells about the most recent instance: a different value does not prove that
                    # the editor is closed or wrong, it is a lack of signal. That is why this warns.
                    $warn.Add("PROJECT: the last recorded Unity instance works on '$open', the current project is '$root'. If that is the open editor, you are about to test a copy you did not change")
                }
            }
        }
    } catch { }

    # --- b) Did the compilation get through, or is the editor running on old assemblies?
    # With asmdefs every folder compiles its own DLL, and Assembly-CSharp.dll may stay old or
    # not exist at all: the right comparison is between the newest .cs and the newest DLL in
    # Library/ScriptAssemblies. If no DLL was rewritten after the last change, the editor
    # has not recompiled yet or the compilation failed.
    try {
        $asmDir = Join-Path $root 'Library/ScriptAssemblies'
        if (Test-Path -LiteralPath $asmDir) {
            $dll = Get-ChildItem -LiteralPath $asmDir -Filter '*.dll' -File |
                Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
            if ($dll) {
                $newest = ''
                $newestTime = [datetime]::MinValue
                # Packages/ holds only embedded/local packages: the registry ones are in Library/.
                foreach ($sub in @('Assets', 'Packages')) {
                    $dir = Join-Path $root $sub
                    if (-not (Test-Path -LiteralPath $dir)) { continue }
                    foreach ($file in [System.IO.Directory]::EnumerateFiles($dir, '*.cs', [System.IO.SearchOption]::AllDirectories)) {
                        if (-not $file.EndsWith('.cs', [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                        # Unity does not compile hidden folders (.x), those ending in ~ and StreamingAssets.
                        if ($file.Substring($root.Length) -match '[\\/](\.[^\\/]*|[^\\/]*~|StreamingAssets)[\\/]') { continue }
                        $time = [System.IO.File]::GetLastWriteTimeUtc($file)
                        if ($time -gt $newestTime) { $newestTime = $time; $newest = $file }
                    }
                }
                if ($newest -and $newestTime -gt $dll.LastWriteTimeUtc) {
                    $warn.Add(("ASSEMBLY STALE: '{0}' (changed at {1:HH:mm:ss}) is newer than the last compiled DLL, {2} ({3:HH:mm:ss}). The compilation is not finished (or it failed): the Play would run on the old code" -f
                            (Split-Path $newest -Leaf), $newestTime.ToLocalTime(), $dll.Name, $dll.LastWriteTimeUtc.ToLocalTime()))
                }
            }
        }
    } catch { }

    # --- c) Is the open scene the one meant to be tested? (with several scenes loaded the active one counts)
    try {
        $sceneFile = Join-Path $root 'Library/LastSceneManagerSetup.txt'
        if (Test-Path -LiteralPath $sceneFile) {
            $first = ''; $active = ''; $current = ''
            foreach ($line in (Get-Content -LiteralPath $sceneFile -Encoding UTF8)) {
                if ($line -match '^\s*-?\s*path:\s*(.+?)\s*$') {
                    $current = $Matches[1]
                    if (-not $first) { $first = $current }
                } elseif ($line -match '^\s*isActive:\s*1\s*$' -and $current -and -not $active) {
                    $active = $current
                }
            }
            $openScene = if ($active) { $active } else { $first }
            if ($openScene) {
                if ($ExpectedScene) {
                    if ((Get-NormalPath $openScene) -ne (Get-NormalPath $ExpectedScene)) {
                        $warn.Add("SCENE: open '$openScene', expected '$ExpectedScene'")
                    }
                } elseif ($warn.Count -gt 0) {
                    # With no expected scene there is nothing to judge: saying it at every Play would be noise,
                    # and a hook that always speaks stops being read. It is added only as
                    # context, when something else already does not add up.
                    $warn.Add("(open scene: '$openScene')")
                }
            }
        }
    } catch { }

    # --- outcome
    if ($warn.Count -gt 0) {
        $tail = if ($Block -and -not $Plain) {
            " -- Play NOT run (preflight with -Block): fix the environment and try again."
        } else {
            " -- check before reading the result as a defect in the code. (warning, not a block)"
        }
        Send-Result ('[preflight Play] ' + ($warn -join ' | ') + $tail) $true
    }
} catch { }
exit 0

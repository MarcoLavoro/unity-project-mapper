# preflight-play.ps1 -- controllo d'ambiente prima di un Play di Unity (hook PreToolUse di Claude Code).
#
# COSA CONTROLLA. Tre condizioni d'ambiente che, se sbagliate, fanno leggere il risultato di un Play
# come un difetto del codice:
#   a) PROGETTO  l'editor lavora su QUESTA copia del progetto?  (ultima riga "WorkingDir:" di Editor.log)
#   b) ASSEMBLY  gli script sono stati ricompilati dopo l'ultima modifica a un .cs?
#   c) SCENA     la scena aperta e' quella attesa?               (giudicata solo con -ExpectedScene)
#
# COME PARLA. Il testo semplice che un PreToolUse scrive su stdout NON arriva al modello. Lo script
# stampa quindi il JSON previsto da Claude Code,
#   {"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"[preflight Play] ..."}}
# che il modello riceve insieme al risultato del Play. Niente da segnalare -> nessun output.
# Esce SEMPRE con 0, anche se un controllo si rompe: un preflight guasto non deve impedire il Play.
#
# PERCHE' AVVISO E NON BLOCCO. In una cartella con piu' copie dello stesso progetto puo' essere
# legittimo lavorare volutamente sull'altra. Il valore qui non e' il blocco: e' smentire subito una
# premessa falsa ("sto testando la copia che ho modificato") nel momento esatto in cui nasce.
#
# PROMOZIONE A BLOCCO (dopo un periodo senza falsi positivi): aggiungi -Block al comando dell'hook.
# Lo stesso messaggio esce come "permissionDecision":"deny" + "permissionDecisionReason" e Claude Code
# non esegue il Play finche' l'ambiente non e' a posto. Cambiare soltanto l'exit code in 2 non basta:
# con exit 2 il modello legge stderr, e questo script scrive su stdout.
#
# INSTALLAZIONE. In .claude/settings.local.json del PROGETTO (path assoluto = specifico della macchina):
#   "PreToolUse": [{ "matcher": "mcp__unity-mcp__Unity_ManageEditor",
#     "hooks": [{ "type": "command",
#       "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"<PATH>/preflight-play.ps1\" -ExpectedScene \"Assets/Scenes/Main.unity\"" }]}]
# Il matcher e' il nome completo del tool: mcp__<nome del server MCP>__<tool>. Se il server Unity e'
# registrato con un altro nome, o da' il comando Play con un altro tool, il matcher va adeguato
# (references/mcp-extraction.md, sezione "Quale server MCP"): senza corrispondenza l'hook non scatta mai.
# Lo script riconosce il Play dal campo tool_input.Action = "Play" dell'input dell'hook.
#
# PARAMETRI
#   -ExpectedScene  scena che si testa di solito (es. Assets/Scenes/Main.unity). Vuota = la scena
#                   aperta viene solo riportata, e solo se c'e' gia' un altro avviso.
#   -Block          nega il Play invece di avvisare (vedi sopra).
#   -Plain          uso a mano, fuori dagli hook: non legge stdin, controlla sempre, stampa una riga di testo.
#   -ProjectRoot    root del progetto Unity, se non e' la cartella da cui parte la sessione.
#   -EditorLog      percorso di Editor.log, se non e' quello standard del sistema operativo:
#                   Windows %LOCALAPPDATA%\Unity\Editor\Editor.log | macOS ~/Library/Logs/Unity/Editor.log
#                   | Linux ~/.config/unity3d/Editor.log
#
# PORTABILITA'. Gira con Windows PowerShell 5.1 e con PowerShell 7 (pwsh) su Windows, macOS e Linux;
# su macOS/Linux il comando dell'hook comincia con "pwsh" al posto di "powershell".
#
# LIMITI DICHIARATI. La riga "WorkingDir:" di Editor.log e Library/LastSceneManagerSetup.txt sono
# dettagli interni di Unity, non documentati: se cambiano formato il controllo relativo tace, non sbaglia.
#
# Sorgente in solo ASCII di proposito: Windows PowerShell 5.1 legge i file senza BOM nel codepage ANSI.

param(
    [string]$ExpectedScene = '',
    [string]$ProjectRoot = '',
    [string]$EditorLog = '',
    [switch]$Block,
    [switch]$Plain
)

$ErrorActionPreference = 'Stop'

# stdout scritto a byte UTF-8: l'encoding della console (OEM su Windows) non entra in gioco.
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
    # Caratteri non ASCII (nomi di scena, cartelle) come \uXXXX: JSON valido qualunque sia la console.
    $json = [regex]::Replace($json, '[^\x20-\x7E]', [System.Text.RegularExpressions.MatchEvaluator] {
            param($m) '\u{0:x4}' -f [int][char]$m.Value })
    Write-Utf8Line $json
}

function Get-NormalPath([string]$Path) {
    if (-not $Path) { return '' }
    return ($Path -replace '\\', '/').Trim().TrimEnd('/').ToLowerInvariant()
}

try {
    # --- 1. E' un Play? Il matcher intercetta tutte le azioni di ManageEditor: qui interessa solo Play.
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

    # --- 2. Root del progetto Unity
    $root = $null
    foreach ($candidate in @($ProjectRoot, $env:CLAUDE_PROJECT_DIR, $hookCwd, (Get-Location).Path)) {
        if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'ProjectSettings/ProjectVersion.txt'))) {
            $root = (Resolve-Path -LiteralPath $candidate).Path
            break
        }
    }
    if (-not $root) {
        # Errore di configurazione, non d'ambiente: va detto (un preflight che tace sembra un via libera),
        # ma non blocca mai.
        Send-Result '[preflight Play] NON ESEGUITO: nessun progetto Unity (ProjectSettings/ProjectVersion.txt) nella cartella della sessione. Aggiungi -ProjectRoot "<root del progetto>" al comando dell''hook.' $false
        exit 0
    }

    $warn = New-Object System.Collections.Generic.List[string]

    # --- a) L'istanza dell'editor che sta per eseguire e' aperta sulla copia che abbiamo modificato?
    # Editor.log si legge DALLA CODA: le prime occorrenze di "WorkingDir:" sono sessioni vecchie e
    # danno la risposta opposta a quella giusta. Vale l'ultima.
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
                    # Editor.log racconta solo l'istanza piu' recente: un valore diverso non prova che
                    # l'editor sia chiuso o sbagliato, e' assenza di segnale. Per questo si avvisa.
                    $warn.Add("PROGETTO: l'ultima istanza Unity registrata lavora su '$open', il progetto corrente e' '$root'. Se l'editor aperto e' quello, stai per testare una copia che non hai modificato")
                }
            }
        }
    } catch { }

    # --- b) La compilazione e' arrivata a destinazione, o l'editor gira su assembly vecchie?
    # Con gli asmdef ogni cartella compila la sua DLL, e Assembly-CSharp.dll puo' restare vecchia o
    # non esistere affatto: il confronto giusto e' tra il .cs piu' recente e la DLL piu' recente di
    # Library/ScriptAssemblies. Se dopo l'ultima modifica nessuna DLL e' stata riscritta, l'editor
    # non ha ancora ricompilato oppure la compilazione e' fallita.
    try {
        $asmDir = Join-Path $root 'Library/ScriptAssemblies'
        if (Test-Path -LiteralPath $asmDir) {
            $dll = Get-ChildItem -LiteralPath $asmDir -Filter '*.dll' -File |
                Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
            if ($dll) {
                $newest = ''
                $newestTime = [datetime]::MinValue
                # Packages/ contiene solo i package embedded/locali: quelli del registry stanno in Library/.
                foreach ($sub in @('Assets', 'Packages')) {
                    $dir = Join-Path $root $sub
                    if (-not (Test-Path -LiteralPath $dir)) { continue }
                    foreach ($file in [System.IO.Directory]::EnumerateFiles($dir, '*.cs', [System.IO.SearchOption]::AllDirectories)) {
                        if (-not $file.EndsWith('.cs', [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                        # Unity non compila le cartelle nascoste (.x), quelle che finiscono in ~ e StreamingAssets.
                        if ($file.Substring($root.Length) -match '[\\/](\.[^\\/]*|[^\\/]*~|StreamingAssets)[\\/]') { continue }
                        $time = [System.IO.File]::GetLastWriteTimeUtc($file)
                        if ($time -gt $newestTime) { $newestTime = $time; $newest = $file }
                    }
                }
                if ($newest -and $newestTime -gt $dll.LastWriteTimeUtc) {
                    $warn.Add(("ASSEMBLY STALE: '{0}' (modificato alle {1:HH:mm:ss}) e' piu' recente dell'ultima DLL compilata, {2} ({3:HH:mm:ss}). La compilazione non e' finita (o e' fallita): il Play girerebbe sul codice vecchio" -f
                            (Split-Path $newest -Leaf), $newestTime.ToLocalTime(), $dll.Name, $dll.LastWriteTimeUtc.ToLocalTime()))
                }
            }
        }
    } catch { }

    # --- c) La scena aperta e' quella che si intende testare? (con piu' scene caricate vale quella attiva)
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
                        $warn.Add("SCENA: aperta '$openScene', attesa '$ExpectedScene'")
                    }
                } elseif ($warn.Count -gt 0) {
                    # Senza scena attesa non c'e' niente da giudicare: dirla a ogni Play sarebbe rumore,
                    # e un hook che parla sempre smette di essere letto. La si aggiunge solo come
                    # contesto, quando c'e' gia' qualcos'altro che non torna.
                    $warn.Add("(scena aperta: '$openScene')")
                }
            }
        }
    } catch { }

    # --- esito
    if ($warn.Count -gt 0) {
        $tail = if ($Block -and -not $Plain) {
            " -- Play NON eseguito (preflight con -Block): sistema l'ambiente e riprova."
        } else {
            " -- verifica prima di interpretare il risultato come un difetto del codice. (avviso, non blocco)"
        }
        Send-Result ('[preflight Play] ' + ($warn -join ' | ') + $tail) $true
    }
} catch { }
exit 0

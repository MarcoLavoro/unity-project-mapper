# Hook pmap (WARN-ONLY): controlla che pmap/ resti modulare, indicizzato e token-efficiente.
# Esce SEMPRE 0. Due modi, stesse soglie:
#   default       -> SessionStart: controlla tutta pmap/ -> avviso PMAP GONFIO.
#   -TouchedFile  -> PostToolUse su Edit/Write: controlla SOLO il file appena scritto (percorso
#                    letto dal JSON su stdin) -> avviso PMAP SFORATO. Sotto soglia: silenzio.
#                    Se il file scritto e' di fine task (STATUS, CHANGELOG, lessons, quick-lookup)
#                    e in INDEX restano topic strutturali incompleti -> avviso PMAP COPERTURA.
#
# Perche' alla scrittura: chi scrive ha gia' il file in contesto, potare li' costa poco. Se si
# aspetta l'avvio dopo, il file gonfio va riletto apposta e va interrotto l'utente per chiedere.
# SessionStart resta la rete: scritture da shell (PostToolUse non le vede), file gia' gonfi, layout vecchio.
#
# Perche' a inizio sessione e non a fine: a fine sessione l'avviso arriva quando i file gonfi
# sono gia' stati letti per tutta la sessione (costo pagato) e il contesto e' pieno, quindi la
# potatura costa il massimo. All'avvio il contesto e' vuoto: si pota prima di pagare.
#
# Perche' in CARATTERI e non in righe: il costo in token segue i caratteri. Un file di 250 righe
# da 170 c l'una pesa come uno di 700 righe corte e sfugge a una soglia in righe.
#
# Senza pmap/ ma con PROJECT_MAP.md/PROJECT_STATUS.md (layout pre-pmap) avvisa PMAP VECCHIO -> migrazione.
#
# PMAP INDICE (solo all'avvio): file di map/ senza riga nel routing di INDEX.md. Un topic che
# l'indice non cita non verra' mai aperto: e' scritto ma perso. Si corregge senza chiedere.
#
# PMAP COPERTURA (alla scrittura): misurato su 14 progetti, in Progressive la mappa cresceva quasi
# solo in lessons e quick-lookup, mentre architettura, entry point e modelli restavano parziali
# per settimane. La regola "fai Grow" in prosa non scattava. Qui scatta da sola nel momento giusto:
# quando a fine task si sta scrivendo il taccuino, il codice letto e' ancora in contesto e
# riversarlo nel topic di competenza costa quasi zero. Al massimo un avviso ogni $CoverageCooldownMin.
#
# Questo file e' IDENTICO in project-mapper e unity-project-mapper: il nome della skill da citare
# negli avvisi si ricava dalla cartella in cui lo script e' installato, non e' scritto a mano.
#
# PMAP GONFIO NON autorizza l'housekeeping: la skill deve CHIEDERE all'utente se farlo ora o
# rimandare e procedere col task (refactor aperto, hotfix, pmap con modifiche non committate).
# PMAP SFORATO invece si sistema subito senza chiedere: riguarda solo il file appena scritto.
#
# Uso in .claude/settings.local.json del PROGETTO:
#   "SessionStart": [{ "hooks": [{ "type": "command",
#     "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"<PATH>/housekeeping-check.ps1\"" }]}]
#   PostToolUse: stesso comando + -TouchedFile (blocco completo in pmap-guard-hook.json).
# Installazione, consenso e portabilita' -> references/hook-setup.md.
#
# Gira con Windows PowerShell 5.1. Su macOS/Linux, e ovunque ci sia bash, c'e' il gemello
# housekeeping-check.sh: stesse soglie e stessi avvisi. Se cambi una soglia o un testo qui,
# cambialo anche li'.
#
# -DraftsDir (OPT-IN, vuoto = spento): cartella del progetto con bozze da inviare (richieste al
# team, mail, ticket). Se indicata, all'avvio segnala BOZZE FERME per i file piu' vecchi di
# -DraftsMaxHours. Esempio: ... -File "<PATH>/housekeeping-check.ps1" -DraftsDir "bozze"

param(
    [string]$DraftsDir = '',
    [int]$DraftsMaxHours = 48,
    [switch]$TouchedFile
)

$ErrorActionPreference = 'SilentlyContinue'

# MODIFICABILE: soglie in caratteri (~4 c = 1 token). Fanno fede queste: i numeri citati nelle
# SKILL.md e nei protocolli sono un promemoria e vanno riallineati se cambi qualcosa qui.
$IndexMaxChars     = 4000    # INDEX.md: letto ogni sessione -> il piu' stretto
$StatusMaxChars    = 3000    # STATUS.md: solo task corrente
$TopicMaxChars     = 6000    # ogni map/*.md: oltre -> spezza il topic in sotto-topic
$ChangelogMaxChars = 20000   # CHANGELOG.md: finestra live, poi archivio
$LongLineChars     = 300     # riga oltre questo = paragrafo -> riscrivi come `file:riga` + sintesi

# MODIFICABILE: avviso di copertura.
$CoverageCooldownMin = 30    # minuti minimi tra due PMAP COPERTURA nella stessa sessione
$CoverageMaxListed   = 6     # topic elencati al massimo (i primi: mai esplorati, poi i piu' vecchi)
# Topic che crescono per accumulo: restano "parziale" per natura, non contano come incompleti...
$AccumulationTopics  = '(?i)lesson|lookup|not[ -]touch|gotcha'
# ...e scriverci e' il segnale di fine task che fa partire il controllo (insieme a STATUS e CHANGELOG).
$EndOfTaskFiles      = '(?i)^(STATUS\.md|CHANGELOG\.md|map/.*(lesson|lookup).*)$'

$root = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { (Get-Location).Path }

# Skill da citare negli avvisi = cartella che contiene assets/ (project-mapper o unity-project-mapper).
$skillDir = Split-Path $PSScriptRoot -Parent
$skill = Split-Path $skillDir -Leaf
if ($skill -notlike '*project-mapper') { $skill = 'project-mapper' }

# Puntatore alla reference da aprire: percorso assoluto se lo script gira dalla cartella della skill
# (cosi' si apre solo quel file, senza caricare SKILL.md), altrimenti nome skill + percorso relativo.
function Get-RefPointer([string]$File) {
    $f = Join-Path (Join-Path $skillDir 'references') $File
    if (Test-Path $f) { return $f.Replace('\', '/') }
    return $skill + ', references/' + $File
}

# pmap sta in pmap/, in .claude/pmap o in .opencode/pmap (variante OpenCode) a seconda di come
# e' stato installato: si trova da solo.
# Se esistono entrambe vince quella con l'INDEX.md piu' recente, come fa la skill.
$candidates = @("$root/.claude/pmap", "$root/.opencode/pmap", "$root/pmap") | Where-Object { Test-Path $_ }
$pmap = $candidates | Sort-Object { $i = Get-Item (Join-Path $_ 'INDEX.md'); if ($i) { $i.LastWriteTime } else { [datetime]::MinValue } } -Descending | Select-Object -First 1

# Tetto in caratteri di un file pmap (nome relativo a pmap/, slash '/'). $null = nessun tetto
# (archivi, decisions/): non si leggono mai interi.
function Get-PmapLimit([string]$Name) {
    switch -Wildcard ($Name) {
        'INDEX.md'     { return $IndexMaxChars }
        'STATUS.md'    { return $StatusMaxChars }
        'CHANGELOG.md' { return $ChangelogMaxChars }
        'map/*.md'     { return $TopicMaxChars }
    }
    return $null
}

# Misura un file pmap. Over = testo "nome(size>tetto)" o $null; LongLines = numero di righe-paragrafo.
# Ritorna $null se il file non ha tetto o non esiste.
function Measure-PmapFile([string]$Name) {
    $limit = Get-PmapLimit $Name
    $f = Join-Path $pmap $Name
    if (-not $limit -or -not (Test-Path $f)) { return $null }
    $text = Get-Content $f -Raw -Encoding UTF8
    $size = $text.Length
    $over = if ($size -gt $limit) { '{0}({1}c>{2})' -f $Name, $size, $limit } else { $null }
    # Il CHANGELOG e' append-only e mai letto intero: la sua forma la governa il template.
    $long = if ($Name -eq 'CHANGELOG.md') { 0 } else { @($text -split "`n" | Where-Object { $_.Length -gt $LongLineChars }).Count }
    return [pscustomobject]@{ Over = $over; LongLines = $long }
}

# Inietta testo in contesto via additionalContext. ConvertTo-Json fa l'escaping da solo - mai
# comporre il JSON a mano concatenando stringhe.
# Il JSON esce come byte UTF-8 scritti direttamente su stdout: passando da Write-Output userebbe la
# codepage della console, e una lettera accentata (nel nome di un topic, o nella cartella utente
# del puntatore alla reference) arriverebbe corrotta a chi legge.
function Write-HookContext([string]$EventName, [string]$Text) {
    $payload = @{ hookSpecificOutput = @{ hookEventName = $EventName; additionalContext = $Text } }
    $json = $payload | ConvertTo-Json -Compress -Depth 4
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($json + "`n")
    $stdout = [Console]::OpenStandardOutput()
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
}

# Topic strutturali che INDEX segna non esplorati o parziali, come testo ASCII pronto per l'avviso:
# "map/5-domain-models.md (non esplorato)". Prima i mai esplorati, poi i parziali dal piu' vecchio.
function Get-IncompleteTopics {
    $white  = [string][char]0x2B1C                 # quadrato bianco = non esplorato
    $yellow = [char]::ConvertFromUtf32(0x1F7E1)    # cerchio giallo  = parziale
    $found = foreach ($row in (Get-Content (Join-Path $pmap 'INDEX.md') -Encoding UTF8)) {
        if (-not $row.TrimStart().StartsWith('|') -or $row -match $AccumulationTopics) { continue }
        $cells = $row.Trim().Trim('|').Split('|')
        if ($cells.Count -lt 3) { continue }
        $cov = $cells[$cells.Count - 1]
        $rank = if ($cov.Contains($white)) { 0 } elseif ($cov.Contains($yellow)) { 1 } else { continue }
        $date = if ($cov -match '\d{4}-\d{2}-\d{2}') { $Matches[0] } else { '' }
        $file = $cells[$cells.Count - 2].Trim().Trim('`')
        $state = if ($rank -eq 0) { 'non esplorato' } elseif ($date) { 'parziale ' + $date } else { 'parziale, senza data' }
        [pscustomobject]@{ Rank = $rank; Date = $date; Text = ('{0} ({1})' -f $file, $state) }
    }
    return @($found | Sort-Object Rank, Date | ForEach-Object { $_.Text })
}

# Avviso PMAP COPERTURA, o $null se non serve: nessun topic incompleto, oppure gia' dato da poco in
# questa sessione (file-segnale nella cartella temporanea, uno per sessione).
function Get-CoverageNudge([string]$SessionId) {
    $topics = Get-IncompleteTopics
    if ($topics.Count -eq 0) { return $null }
    if (-not $SessionId) { $SessionId = Get-Date -Format 'yyyyMMdd' }
    $flag = Join-Path ([System.IO.Path]::GetTempPath()) ('pmap-copertura-' + ($SessionId -replace '[^\w-]', '') + '.flag')
    $last = Get-Item $flag
    if ($last -and $last.LastWriteTime -gt (Get-Date).AddMinutes(-$CoverageCooldownMin)) { return $null }
    Set-Content -Path $flag -Value '' -Encoding ASCII
    $list = ($topics | Select-Object -First $CoverageMaxListed) -join ', '
    if ($topics.Count -gt $CoverageMaxListed) { $list += (' +{0} altri' -f ($topics.Count - $CoverageMaxListed)) }
    return 'PMAP COPERTURA: topic strutturali incompleti: ' + $list + ' -> se in questo task hai letto o modificato codice di uno di questi, scrivi ORA nel suo file cio'' che hai gia'' in contesto (file:riga + una riga) invece che in lessons/quick-lookup, poi aggiorna marcatore e data in INDEX.md. Senza chiedere. Nessuno toccato: ignora, non esplorare apposta. Se stai chiudendo la sessione (handoff, contesto in esaurimento): non scrivere nei topic, annota quelli toccati in STATUS.archive.md sez. Grow. Come: ' + (Get-RefPointer 'grow.md')
}

if ($TouchedFile) {
    if (-not $pmap) { exit 0 }
    # stdin letto come UTF-8 esplicito: la codepage della console romperebbe i percorsi accentati.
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
        if ($m.Over)              { $parts += 'oltre soglia ' + $m.Over }
        if ($m.LongLines -gt 0)   { $parts += ('{0}: {1} righe-paragrafo >{2}c' -f $name, $m.LongLines, $LongLineChars) }
        $notes += 'PMAP SFORATO: ' + ($parts -join ' ; ') + ' -> finite le modifiche a questo file, riportalo sotto soglia ORA, senza chiedere e senza toccare altri file gonfi. Niente si perde: si sposta. Come (solo la sezione "Alla scrittura" e quella del file): ' + (Get-RefPointer 'housekeeping-protocol.md')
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

    # Layout vecchio: monolite MAP.md o split STATUS-NOW/REF -> da migrare al layout modulare.
    $legacy = @('MAP.md', 'STATUS-NOW.md', 'STATUS-REF.md') | Where-Object { Test-Path (Join-Path $pmap $_) }

    if ($over -or $longLines -or $legacy) {
        $parts = @()
        if ($over)      { $parts += 'oltre soglia: ' + ($over -join ' ') }
        if ($longLines) { $parts += ('righe-paragrafo >{0}c: ' -f $LongLineChars) + ($longLines -join ' ') }
        if ($legacy)    { $parts += 'layout vecchio da spezzare: ' + ($legacy -join ' ') + ' (topic -> map/N-topic.md; STATUS -> solo task corrente + STATUS.archive.md)' }
        $warn += 'PMAP GONFIO: ' + ($parts -join ' ; ') + ' -> PRIMA di eseguire l''istruzione dell''utente: esponi i punti sopra e CHIEDI se fare HOUSEKEEPING ora (' + (Get-RefPointer 'housekeeping-protocol.md') + ') oppure rimandare e procedere col task. Non decidere da solo, non partire in silenzio. Se rimanda: non riproporlo a ogni turno.'
    }

    # File di map/ che il routing non cita: chi legge INDEX non sapra' mai di doverlo aprire.
    $indexText = Get-Content (Join-Path $pmap 'INDEX.md') -Raw -Encoding UTF8
    if ($indexText) {
        $orphans = @($names | Where-Object { $_ -like 'map/*' -and $indexText.IndexOf($_, [System.StringComparison]::OrdinalIgnoreCase) -lt 0 })
        if ($orphans) {
            $warn += 'PMAP INDICE: senza riga nel routing di INDEX.md: ' + ($orphans -join ' ') + ' -> aggiungi la riga (topic, file, copertura con la data) alla prima scrittura in pmap/, senza chiedere. Non e'' housekeeping.'
        }
    }
}
else {
    # Nessun pmap/ ma mappa della versione pre-pmap (PROJECT_MAP.md monolite, o + PROJECT_STATUS.md):
    # senza questo avviso la migrazione partirebbe solo se l'utente se ne ricorda.
    $legacyFiles = foreach ($dir in @($root, "$root/.claude", "$root/.opencode")) {
        foreach ($name in @('PROJECT_MAP.md', 'PROJECT_STATUS.md')) {
            $f = Join-Path $dir $name
            if (Test-Path $f) { $f.Substring($root.Length).TrimStart('\', '/').Replace('\', '/') }
        }
    }
    if ($legacyFiles) {
        $warn += 'PMAP VECCHIO: ' + (@($legacyFiles) -join ' ') + ' senza pmap/ -> PRIMA di eseguire l''istruzione dell''utente: CHIEDI se migrare ora al layout pmap/ (skill ' + $skill + '-setup, references/reconfigure-protocol.md sez. Migrazione + F) oppure rimandare e procedere col task. Non decidere da solo. Se rimanda: non riproporlo a ogni turno.'
    }
}

# I file-segnale di PMAP COPERTURA delle sessioni finite non servono piu'.
Get-ChildItem ([System.IO.Path]::GetTempPath()) -Filter 'pmap-copertura-*.flag' -File |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-2) } | Remove-Item -Force

# OPT-IN (-DraftsDir): una bozza mai inviata non e' lavoro in corso, e' lavoro perso: o parte o si
# butta. Senza -DraftsDir il controllo non esiste (Join-Path con '' darebbe la root del progetto).
if ($DraftsDir) {
    $drafts = Join-Path $root $DraftsDir
    if (Test-Path $drafts -PathType Container) {
        $limit = (Get-Date).AddHours(-$DraftsMaxHours)
        $old = Get-ChildItem $drafts -Recurse -File | Where-Object { $_.LastWriteTime -lt $limit } | Sort-Object Name
        if ($old) {
            $warn += ('BOZZE FERME da oltre {0}h in {1}/: {2} -> inviare o buttare' -f $DraftsMaxHours, $DraftsDir, (($old | Select-Object -First 5 | ForEach-Object { $_.Name }) -join ', '))
        }
    }
}

if ($warn.Count -gt 0) { Write-HookContext 'SessionStart' ($warn -join ' | ') }
exit 0

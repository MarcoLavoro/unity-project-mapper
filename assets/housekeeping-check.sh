#!/usr/bin/env bash
# Hook pmap (WARN-ONLY) per macOS, Linux e Git Bash: gemello di housekeeping-check.ps1.
# Stesse soglie, stessi avvisi, stesso JSON in uscita. Esce SEMPRE 0.
#
# Il perche' di ogni controllo e' scritto nell'intestazione di housekeeping-check.ps1 e non e'
# ripetuto qui. Le soglie e i testi fanno fede li': se cambi qualcosa in un file, cambialo anche
# nell'altro (sono due file per non obbligare a installare PowerShell fuori da Windows).
#
# Due modi:
#   bash "<PATH>/housekeeping-check.sh"                  -> SessionStart: tutta pmap/
#                                                           (PMAP GONFIO, PMAP INDICE, PMAP VECCHIO)
#   bash "<PATH>/housekeeping-check.sh" --touched-file   -> PostToolUse su Edit/Write: solo il file
#                                                           scritto, percorso letto dal JSON su stdin
#                                                           (PMAP SFORATO, PMAP COPERTURA)
# Opt-in: --drafts-dir <cartella> [--drafts-max-hours 48]  -> BOZZE FERME (vuoto = spento).
# Installazione e blocco per settings.local.json -> references/hook-setup.md.
#
# Usa solo bash, awk, sed, tr, wc, find, sort, grep, date. Con jq installato legge il JSON di
# stdin con jq; senza, con sed (basta per i percorsi normali; non decodifica le sequenze \uXXXX).
# Identico in project-mapper e unity-project-mapper: il nome della skill da citare negli avvisi
# si ricava dalla cartella in cui lo script e' installato.

# MODIFICABILE: soglie in caratteri (~4 c = 1 token). Tenerle uguali a housekeeping-check.ps1.
INDEX_MAX=4000        # INDEX.md: letto ogni sessione -> il piu' stretto
STATUS_MAX=3000       # STATUS.md: solo task corrente
TOPIC_MAX=6000        # ogni map/*.md: oltre -> spezza il topic in sotto-topic
CHANGELOG_MAX=20000   # CHANGELOG.md: finestra live, poi archivio
LONG_LINE=300         # riga oltre questo = paragrafo -> riscrivi come `file:riga` + sintesi
COOLDOWN_MIN=30       # minuti minimi tra due PMAP COPERTURA nella stessa sessione
MAX_LISTED=6          # topic elencati al massimo in PMAP COPERTURA

touched=0
drafts_dir=""
drafts_hours=48
while [ $# -gt 0 ]; do
    case "$1" in
        --touched-file|-TouchedFile) touched=1 ;;
        --drafts-dir|-DraftsDir) drafts_dir="${2:-}"; shift ;;
        --drafts-max-hours|-DraftsMaxHours) drafts_hours="${2:-48}"; shift ;;
    esac
    shift
done

# Git Bash: i percorsi arrivano in forma Windows (C:\...), qui servono in forma POSIX.
to_posix() {
    if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; else printf '%s' "$1"; fi
}

root=$(to_posix "${CLAUDE_PROJECT_DIR:-$PWD}")
root=${root%/}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P)
skill_dir=$(dirname "$script_dir")
skill=$(basename "$skill_dir")
case "$skill" in *project-mapper) ;; *) skill="project-mapper" ;; esac

# Puntatore alla reference da aprire: percorso assoluto se esiste, altrimenti skill + relativo.
ref_pointer() {
    if [ -f "$skill_dir/references/$1" ]; then printf '%s' "$skill_dir/references/$1"
    else printf '%s, references/%s' "$skill" "$1"; fi
}

# pmap sta in .claude/pmap, .opencode/pmap o pmap/: se ce n'e' piu' d'una vince quella con
# l'INDEX.md piu' recente.
pmap=""
for c in "$root/.claude/pmap" "$root/.opencode/pmap" "$root/pmap"; do
    [ -d "$c" ] || continue
    if [ -z "$pmap" ] || [ "$c/INDEX.md" -nt "$pmap/INDEX.md" ]; then pmap=$c; fi
done

# Tetto in caratteri di un file pmap (nome relativo a pmap/). Vuoto = nessun tetto.
limit_for() {
    case "$1" in
        INDEX.md) echo "$INDEX_MAX" ;;
        STATUS.md) echo "$STATUS_MAX" ;;
        CHANGELOG.md) echo "$CHANGELOG_MAX" ;;
        map/*.md) echo "$TOPIC_MAX" ;;
    esac
}

# Caratteri di un file UTF-8, contati come li conta PowerShell (unita' UTF-16): un byte iniziale
# per carattere, i caratteri a 4 byte (alcune emoji) valgono 2, il BOM non conta. Si contano i
# byte invece di usare `wc -m` perche' quello dipende dalla lingua impostata nel terminale.
char_count() {
    local lead four bom=0
    lead=$(LC_ALL=C tr -d '\200-\277' < "$1" | wc -c | tr -d ' ')
    four=$(LC_ALL=C tr -cd '\360-\367' < "$1" | wc -c | tr -d ' ')
    [ "$(head -c 3 "$1" | od -An -tx1 | tr -d ' \n')" = "efbbbf" ] && bom=1
    echo $((lead + four - bom))
}

# Misura un file pmap: imposta M_OVER ("nome(size>tetto)" o vuoto) e M_LONG (righe-paragrafo).
# Ritorna 1 se il file non ha tetto o non esiste.
measure() {
    local limit size
    M_OVER=""; M_LONG=0
    limit=$(limit_for "$1")
    [ -n "$limit" ] && [ -f "$pmap/$1" ] || return 1
    size=$(char_count "$pmap/$1")
    [ "$size" -gt "$limit" ] && M_OVER="$1(${size}c>${limit})"
    # Il CHANGELOG e' append-only e mai letto intero: la sua forma la governa il template.
    if [ "$1" != "CHANGELOG.md" ]; then
        M_LONG=$(LC_ALL=C tr -d '\200-\277' < "$pmap/$1" | LC_ALL=C awk -v m="$LONG_LINE" 'length($0) > m { n++ } END { print n + 0 }')
    fi
    return 0
}

# JSON per additionalContext. Nei testi entrano solo nomi di file e frasi fisse: basta fare
# l'escape di backslash e virgolette e togliere tab e a-capo.
emit() {
    local text
    text=$(printf '%s' "$2" | LC_ALL=C tr '\t\r\n' '   ' | LC_ALL=C sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
    printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$1" "$text"
}

# Topic strutturali che INDEX segna non esplorati (quadrato bianco) o parziali (cerchio giallo),
# uno per riga: "map/5-domain-models.md (non esplorato)". Prima i mai esplorati, poi i parziali
# dal piu' vecchio. I topic che crescono per accumulo (lessons, lookup, not touch) non contano.
incomplete_topics() {
    LC_ALL=C awk '
        BEGIN { white = "\342\254\234"; yellow = "\360\237\237\241" }
        {
            row = $0
            gsub(/^[ \t\r]+|[ \t\r]+$/, "", row)
            if (substr(row, 1, 1) != "|") next
            if (tolower(row) ~ /lesson|lookup|not[ -]touch|gotcha/) next
            sub(/^[|]+/, "", row); sub(/[|]+$/, "", row)
            n = split(row, c, "|")
            if (n < 3) next
            cov = c[n]
            if (index(cov, white)) rank = 0
            else if (index(cov, yellow)) rank = 1
            else next
            date = ""
            if (match(cov, /[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/)) date = substr(cov, RSTART, RLENGTH)
            file = c[n - 1]
            gsub(/^[ \t]+|[ \t]+$/, "", file); gsub(/^`+|`+$/, "", file)
            if (rank == 0) state = "non esplorato"
            else if (date != "") state = "parziale " date
            else state = "parziale, senza data"
            printf "%d\t%s\t%s (%s)\n", rank, date, file, state
        }' "$pmap/INDEX.md" 2>/dev/null | LC_ALL=C sort -s -t "$(printf '\t')" -k1,1n -k2,2 | cut -f3
}

# Avviso PMAP COPERTURA in NUDGE, o ritorno 1 se non serve: nessun topic incompleto, oppure gia'
# dato da poco in questa sessione (file-segnale nella cartella temporanea, uno per sessione).
coverage_nudge() {
    local topics sid tmp flag total list
    NUDGE=""
    topics=$(incomplete_topics)
    [ -n "$topics" ] || return 1
    sid=$(printf '%s' "${1:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
    [ -n "$sid" ] || sid=$(date +%Y%m%d)
    tmp=${TMPDIR:-/tmp}; tmp=${tmp%/}
    flag="$tmp/pmap-copertura-$sid.flag"
    if [ -f "$flag" ] && [ -n "$(find "$flag" -mmin "-$COOLDOWN_MIN" 2>/dev/null)" ]; then return 1; fi
    : > "$flag" 2>/dev/null
    total=$(printf '%s\n' "$topics" | wc -l | tr -d ' ')
    list=$(printf '%s\n' "$topics" | head -n "$MAX_LISTED" | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
    [ "$total" -gt "$MAX_LISTED" ] && list="$list +$((total - MAX_LISTED)) altri"
    NUDGE="PMAP COPERTURA: topic strutturali incompleti: $list -> se in questo task hai letto o modificato codice di uno di questi, scrivi ORA nel suo file cio' che hai gia' in contesto (file:riga + una riga) invece che in lessons/quick-lookup, poi aggiorna marcatore e data in INDEX.md. Senza chiedere. Nessuno toccato: ignora, non esplorare apposta. Se stai chiudendo la sessione (handoff, contesto in esaurimento): non scrivere nei topic, annota quelli toccati in STATUS.archive.md sez. Grow. Come: $(ref_pointer grow.md)"
    return 0
}

# Valore di un campo stringa del JSON di stdin (tool_input.file_path, session_id).
json_field() {
    if command -v jq >/dev/null 2>&1; then
        case "$1" in
            file_path) printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null ;;
            *) printf '%s' "$input" | jq -r --arg k "$1" '.[$k] // empty' 2>/dev/null ;;
        esac
    else
        printf '%s' "$input" | tr -d '\r\n' |
            sed -nE 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' |
            sed -e 's/\\\\/\\/g' -e 's/\\\//\//g' -e 's/\\"/"/g'
    fi
}

# Cartella in forma canonica. Su Git Bash la stessa cartella puo' avere due nomi (la Temp di
# Windows e' anche /tmp): il giro cygpath -m / -u li riporta a uno solo, cosi' il confronto regge.
canon_dir() {
    local d
    d=$(cd "$1" 2>/dev/null && pwd -P) || return 1
    if command -v cygpath >/dev/null 2>&1; then cygpath -u "$(cygpath -m "$d")"; else printf '%s' "$d"; fi
}

if [ "$touched" -eq 1 ]; then
    [ -n "$pmap" ] || exit 0
    input=$(cat)
    path=$(json_field file_path)
    [ -n "$path" ] || exit 0
    path=$(to_posix "$path")

    base=$(canon_dir "$pmap")
    full_dir=$(canon_dir "$(dirname "$path")")
    [ -n "$base" ] && [ -n "$full_dir" ] || exit 0
    full="$full_dir/$(basename "$path")"
    case "$full" in "$base"/*) name=${full#"$base"/} ;; *) exit 0 ;; esac

    notes=""
    if measure "$name" && { [ -n "$M_OVER" ] || [ "$M_LONG" -gt 0 ]; }; then
        parts=""
        [ -n "$M_OVER" ] && parts="oltre soglia $M_OVER"
        if [ "$M_LONG" -gt 0 ]; then
            [ -n "$parts" ] && parts="$parts ; "
            parts="${parts}${name}: ${M_LONG} righe-paragrafo >${LONG_LINE}c"
        fi
        notes="PMAP SFORATO: $parts -> finite le modifiche a questo file, riportalo sotto soglia ORA, senza chiedere e senza toccare altri file gonfi. Niente si perde: si sposta. Come (solo la sezione \"Alla scrittura\" e quella del file): $(ref_pointer housekeeping-protocol.md)"
    fi
    # Scrivere STATUS, CHANGELOG, lessons o quick-lookup e' il segnale di fine task.
    if printf '%s' "$name" | grep -qiE '^(STATUS\.md|CHANGELOG\.md|map/.*(lesson|lookup).*)$'; then
        if coverage_nudge "$(json_field session_id)"; then
            [ -n "$notes" ] && notes="$notes | "
            notes="${notes}${NUDGE}"
        fi
    fi
    [ -n "$notes" ] && emit PostToolUse "$notes"
    exit 0
fi

warn=""
add_warn() { [ -n "$warn" ] && warn="$warn | "; warn="${warn}$1"; }

if [ -n "$pmap" ]; then
    names="INDEX.md STATUS.md CHANGELOG.md"
    over=""; long_lines=""; orphans=""
    check() {
        measure "$1" || return 0
        [ -n "$M_OVER" ] && over="${over:+$over }$M_OVER"
        [ "$M_LONG" -gt 0 ] && long_lines="${long_lines:+$long_lines }$1(${M_LONG})"
        return 0
    }
    for n in $names; do check "$n"; done
    for f in "$pmap"/map/*.md; do
        [ -f "$f" ] || continue
        n="map/${f##*/}"
        check "$n"
        # File di map/ che il routing non cita: chi legge INDEX non sapra' mai di doverlo aprire.
        if [ -s "$pmap/INDEX.md" ] && ! grep -qiF -- "$n" "$pmap/INDEX.md"; then
            orphans="${orphans:+$orphans }$n"
        fi
    done

    # Layout vecchio: monolite MAP.md o split STATUS-NOW/REF -> da migrare al layout modulare.
    legacy=""
    for l in MAP.md STATUS-NOW.md STATUS-REF.md; do
        [ -f "$pmap/$l" ] && legacy="${legacy:+$legacy }$l"
    done

    if [ -n "$over" ] || [ -n "$long_lines" ] || [ -n "$legacy" ]; then
        parts=""
        [ -n "$over" ] && parts="oltre soglia: $over"
        [ -n "$long_lines" ] && parts="${parts:+$parts ; }righe-paragrafo >${LONG_LINE}c: $long_lines"
        [ -n "$legacy" ] && parts="${parts:+$parts ; }layout vecchio da spezzare: $legacy (topic -> map/N-topic.md; STATUS -> solo task corrente + STATUS.archive.md)"
        add_warn "PMAP GONFIO: $parts -> PRIMA di eseguire l'istruzione dell'utente: esponi i punti sopra e CHIEDI se fare HOUSEKEEPING ora ($(ref_pointer housekeeping-protocol.md)) oppure rimandare e procedere col task. Non decidere da solo, non partire in silenzio. Se rimanda: non riproporlo a ogni turno."
    fi
    if [ -n "$orphans" ]; then
        add_warn "PMAP INDICE: senza riga nel routing di INDEX.md: $orphans -> aggiungi la riga (topic, file, copertura con la data) alla prima scrittura in pmap/, senza chiedere. Non e' housekeeping."
    fi
else
    # Nessun pmap/ ma mappa della versione pre-pmap (PROJECT_MAP.md monolite, o + PROJECT_STATUS.md).
    legacy_files=""
    for d in "" ".claude/" ".opencode/"; do
        for n in PROJECT_MAP.md PROJECT_STATUS.md; do
            [ -f "$root/$d$n" ] && legacy_files="${legacy_files:+$legacy_files }$d$n"
        done
    done
    if [ -n "$legacy_files" ]; then
        add_warn "PMAP VECCHIO: $legacy_files senza pmap/ -> PRIMA di eseguire l'istruzione dell'utente: CHIEDI se migrare ora al layout pmap/ (skill ${skill}-setup, references/reconfigure-protocol.md sez. Migrazione + F) oppure rimandare e procedere col task. Non decidere da solo. Se rimanda: non riproporlo a ogni turno."
    fi
fi

# I file-segnale di PMAP COPERTURA delle sessioni finite non servono piu'.
tmp=${TMPDIR:-/tmp}; tmp=${tmp%/}
find "$tmp" -maxdepth 1 -type f -name 'pmap-copertura-*.flag' -mtime +2 -exec rm -f {} + 2>/dev/null

# OPT-IN (--drafts-dir): una bozza mai inviata non e' lavoro in corso, e' lavoro perso.
if [ -n "$drafts_dir" ] && [ -d "$root/$drafts_dir" ]; then
    old=$(find "$root/$drafts_dir" -type f -mmin "+$((drafts_hours * 60))" 2>/dev/null | sed 's|.*/||' | LC_ALL=C sort | head -n 5 | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
    [ -n "$old" ] && add_warn "BOZZE FERME da oltre ${drafts_hours}h in ${drafts_dir}/: $old -> inviare o buttare"
fi

[ -n "$warn" ] && emit SessionStart "$warn"
exit 0

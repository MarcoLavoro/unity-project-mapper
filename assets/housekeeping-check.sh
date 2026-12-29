#!/usr/bin/env bash
# pmap hook (WARN-ONLY) for macOS, Linux and Git Bash: twin of housekeeping-check.ps1.
# Same limits, same warnings, same JSON output. ALWAYS exits 0.
#
# The reason behind each check is in the header of housekeeping-check.ps1 and is not repeated here.
# Limits and texts are authoritative there: if you change something in one file, change it in the
# other too (they are two files so nobody has to install PowerShell outside Windows).
#
# Two modes:
#   bash "<PATH>/housekeeping-check.sh"                  -> SessionStart: the whole pmap/
#                                                           (PMAP BLOATED, PMAP UNINDEXED, PMAP LEGACY)
#   bash "<PATH>/housekeeping-check.sh" --touched-file   -> PostToolUse on Edit/Write: only the file
#                                                           written, path read from the JSON on stdin
#                                                           (PMAP OVERSIZE, PMAP COVERAGE)
# Opt-in: --drafts-dir <folder> [--drafts-max-hours 48]  -> STALE DRAFTS (empty = off).
# Installation and block for settings.local.json -> references/hook-setup.md.
#
# Uses only bash, awk, sed, tr, wc, find, sort, grep, date. With jq installed it reads the stdin
# JSON with jq; without, with sed (enough for normal paths; it does not decode \uXXXX sequences).
# Identical in project-mapper and unity-project-mapper: the skill name quoted in the warnings comes
# from the folder the script is installed in.

# EDITABLE: limits in characters (~4 chars = 1 token). Keep them equal to housekeeping-check.ps1.
INDEX_MAX=4000        # INDEX.md: read every session -> the tightest
STATUS_MAX=3000       # STATUS.md: current task only
TOPIC_MAX=6000        # each map/*.md: beyond -> split the topic into sub-topics
CHANGELOG_MAX=20000   # CHANGELOG.md: live window, then archive
LONG_LINE=300         # a line longer than this = paragraph -> rewrite as `file:line` + summary
COOLDOWN_MIN=30       # minimum minutes between two PMAP COVERAGE in the same session
MAX_LISTED=6          # most topics listed in PMAP COVERAGE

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

# Git Bash: paths arrive in Windows form (C:\...), here they are needed in POSIX form.
to_posix() {
    if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; else printf '%s' "$1"; fi
}

root=$(to_posix "${CLAUDE_PROJECT_DIR:-$PWD}")
root=${root%/}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P)
skill_dir=$(dirname "$script_dir")
skill=$(basename "$skill_dir")
case "$skill" in *project-mapper) ;; *) skill="project-mapper" ;; esac

# Pointer to the reference to open: absolute path if it exists, otherwise skill + relative path.
ref_pointer() {
    if [ -f "$skill_dir/references/$1" ]; then printf '%s' "$skill_dir/references/$1"
    else printf '%s, references/%s' "$skill" "$1"; fi
}

# pmap lives in .claude/pmap, .opencode/pmap or pmap/: if there is more than one, the one with the
# most recent INDEX.md wins.
pmap=""
for c in "$root/.claude/pmap" "$root/.opencode/pmap" "$root/pmap"; do
    [ -d "$c" ] || continue
    if [ -z "$pmap" ] || [ "$c/INDEX.md" -nt "$pmap/INDEX.md" ]; then pmap=$c; fi
done

# Character limit of a pmap file (name relative to pmap/). Empty = no limit.
limit_for() {
    case "$1" in
        INDEX.md) echo "$INDEX_MAX" ;;
        STATUS.md) echo "$STATUS_MAX" ;;
        CHANGELOG.md) echo "$CHANGELOG_MAX" ;;
        map/*.md) echo "$TOPIC_MAX" ;;
    esac
}

# Characters of a UTF-8 file, counted the way PowerShell does (UTF-16 units): one lead byte per
# character, 4-byte characters (some emoji) count as 2, the BOM does not count. Bytes are counted
# instead of using `wc -m` because that one depends on the language set in the terminal.
char_count() {
    local lead four bom=0
    lead=$(LC_ALL=C tr -d '\200-\277' < "$1" | wc -c | tr -d ' ')
    four=$(LC_ALL=C tr -cd '\360-\367' < "$1" | wc -c | tr -d ' ')
    [ "$(head -c 3 "$1" | od -An -tx1 | tr -d ' \n')" = "efbbbf" ] && bom=1
    echo $((lead + four - bom))
}

# Measures a pmap file: sets M_OVER ("name(size>limit)" or empty) and M_LONG (paragraph lines).
# Returns 1 if the file has no limit or does not exist.
measure() {
    local limit size
    M_OVER=""; M_LONG=0
    limit=$(limit_for "$1")
    [ -n "$limit" ] && [ -f "$pmap/$1" ] || return 1
    size=$(char_count "$pmap/$1")
    [ "$size" -gt "$limit" ] && M_OVER="$1(${size}c>${limit})"
    # The CHANGELOG is append-only and never read whole: its shape is ruled by the template.
    if [ "$1" != "CHANGELOG.md" ]; then
        M_LONG=$(LC_ALL=C tr -d '\200-\277' < "$pmap/$1" | LC_ALL=C awk -v m="$LONG_LINE" 'length($0) > m { n++ } END { print n + 0 }')
    fi
    return 0
}

# JSON for additionalContext. The texts hold only file names and fixed sentences: escaping
# backslashes and quotes and dropping tabs and newlines is enough.
emit() {
    local text
    text=$(printf '%s' "$2" | LC_ALL=C tr '\t\r\n' '   ' | LC_ALL=C sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
    printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$1" "$text"
}

# Structural topics that INDEX marks as unexplored (white square) or partial (yellow circle), one
# per line: "map/5-domain-models.md (unexplored)". Never explored first, then partial ones from the
# oldest. Topics that grow by accumulation (lessons, lookup, not touch) do not count.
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
            if (rank == 0) state = "unexplored"
            else if (date != "") state = "partial " date
            else state = "partial, no date"
            printf "%d\t%s\t%s (%s)\n", rank, date, file, state
        }' "$pmap/INDEX.md" 2>/dev/null | LC_ALL=C sort -s -t "$(printf '\t')" -k1,1n -k2,2 | cut -f3
}

# PMAP COVERAGE warning in NUDGE, or returns 1 when not needed: no incomplete topic, or already
# given recently in this session (flag file in the temp folder, one per session).
coverage_nudge() {
    local topics sid tmp flag total list
    NUDGE=""
    topics=$(incomplete_topics)
    [ -n "$topics" ] || return 1
    sid=$(printf '%s' "${1:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
    [ -n "$sid" ] || sid=$(date +%Y%m%d)
    tmp=${TMPDIR:-/tmp}; tmp=${tmp%/}
    flag="$tmp/pmap-coverage-$sid.flag"
    if [ -f "$flag" ] && [ -n "$(find "$flag" -mmin "-$COOLDOWN_MIN" 2>/dev/null)" ]; then return 1; fi
    : > "$flag" 2>/dev/null
    total=$(printf '%s\n' "$topics" | wc -l | tr -d ' ')
    list=$(printf '%s\n' "$topics" | head -n "$MAX_LISTED" | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
    [ "$total" -gt "$MAX_LISTED" ] && list="$list +$((total - MAX_LISTED)) more"
    NUDGE="PMAP COVERAGE: incomplete structural topics: $list -> if in this task you read or changed code belonging to one of them, write what you already have in context into its file NOW (file:line + one line) instead of into lessons/quick-lookup, then update marker and date in INDEX.md. Without asking. None touched: ignore, do not explore on purpose. If you are closing the session (handoff, context running out): do not write into the topics, note the touched ones in STATUS.archive.md, Grow section. How: $(ref_pointer grow.md)"
    return 0
}

# Value of a string field of the stdin JSON (tool_input.file_path, session_id).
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

# Folder in canonical form. On Git Bash the same folder can have two names (the Windows Temp is also
# /tmp): the cygpath -m / -u round trip brings them back to one, so the comparison holds.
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
        [ -n "$M_OVER" ] && parts="over the limit $M_OVER"
        if [ "$M_LONG" -gt 0 ]; then
            [ -n "$parts" ] && parts="$parts ; "
            parts="${parts}${name}: ${M_LONG} paragraph lines >${LONG_LINE}c"
        fi
        notes="PMAP OVERSIZE: $parts -> once your edits to this file are done, bring it back under the limit NOW, without asking and without touching other bloated files. Nothing gets lost: it is moved. How (only the \"On write\" section and the one for that file): $(ref_pointer housekeeping-protocol.md)"
    fi
    # Writing STATUS, CHANGELOG, lessons or quick-lookup is the end-of-task signal.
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
        # Files in map/ the routing does not mention: whoever reads INDEX will never know to open them.
        if [ -s "$pmap/INDEX.md" ] && ! grep -qiF -- "$n" "$pmap/INDEX.md"; then
            orphans="${orphans:+$orphans }$n"
        fi
    done

    # Old layout: monolithic MAP.md or STATUS-NOW/REF split -> to migrate to the modular layout.
    legacy=""
    for l in MAP.md STATUS-NOW.md STATUS-REF.md; do
        [ -f "$pmap/$l" ] && legacy="${legacy:+$legacy }$l"
    done

    if [ -n "$over" ] || [ -n "$long_lines" ] || [ -n "$legacy" ]; then
        parts=""
        [ -n "$over" ] && parts="over the limit: $over"
        [ -n "$long_lines" ] && parts="${parts:+$parts ; }paragraph lines >${LONG_LINE}c: $long_lines"
        [ -n "$legacy" ] && parts="${parts:+$parts ; }old layout to split: $legacy (topics -> map/N-topic.md; STATUS -> current task only + STATUS.archive.md)"
        add_warn "PMAP BLOATED: $parts -> BEFORE carrying out the user's instruction: present the points above and ASK whether to do HOUSEKEEPING now ($(ref_pointer housekeeping-protocol.md)) or postpone it and go on with the task. Do not decide on your own, do not start silently. If postponed: do not bring it up again every turn."
    fi
    if [ -n "$orphans" ]; then
        add_warn "PMAP UNINDEXED: no row in the INDEX.md routing for: $orphans -> add the row (topic, file, coverage with the date) at the first write in pmap/, without asking. This is not housekeeping."
    fi
else
    # No pmap/ but a map from the pre-pmap version (monolithic PROJECT_MAP.md, or + PROJECT_STATUS.md).
    legacy_files=""
    for d in "" ".claude/" ".opencode/"; do
        for n in PROJECT_MAP.md PROJECT_STATUS.md; do
            [ -f "$root/$d$n" ] && legacy_files="${legacy_files:+$legacy_files }$d$n"
        done
    done
    if [ -n "$legacy_files" ]; then
        add_warn "PMAP LEGACY: $legacy_files without pmap/ -> BEFORE carrying out the user's instruction: ASK whether to migrate to the pmap/ layout now (skill ${skill}-setup, references/reconfigure-protocol.md, Migration section + F) or postpone it and go on with the task. Do not decide on your own. If postponed: do not bring it up again every turn."
    fi
fi

# The PMAP COVERAGE flag files of finished sessions are no longer needed (pmap-copertura-* = files
# left by the earlier Italian version).
tmp=${TMPDIR:-/tmp}; tmp=${tmp%/}
find "$tmp" -maxdepth 1 -type f \( -name 'pmap-coverage-*.flag' -o -name 'pmap-copertura-*.flag' \) -mtime +2 -exec rm -f {} + 2>/dev/null

# OPT-IN (--drafts-dir): a draft never sent is not work in progress, it is lost work.
if [ -n "$drafts_dir" ] && [ -d "$root/$drafts_dir" ]; then
    old=$(find "$root/$drafts_dir" -type f -mmin "+$((drafts_hours * 60))" 2>/dev/null | sed 's|.*/||' | LC_ALL=C sort | head -n 5 | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
    [ -n "$old" ] && add_warn "STALE DRAFTS for over ${drafts_hours}h in ${drafts_dir}/: $old -> send or drop"
fi

[ -n "$warn" ] && emit SessionStart "$warn"
exit 0

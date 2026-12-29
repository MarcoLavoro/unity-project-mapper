# Housekeeping Protocol — pruning, splitting and archiving the pmap files

Three ways in, three behaviours. Open only the section that concerns you. In Italian maps the headings have their Italian names (`DA QUI`, `Task corrente`, `Chiusi`…): work on those, do not translate them.

| Way in | Confirmation | Scope |
|---|---|---|
| `PMAP OVERSIZE` (hook after a write) | **No**: it is part of the write | Only the reported file → §On write |
| `PMAP BLOATED` (hook at start) | **Yes**: ask first | All the reported files, after the yes |
| "read INDEX and do HOUSEKEEPING" | Already given | The whole `pmap/` |

## On write (`PMAP OVERSIZE`)

The file is already in context: pruning now is cheap, postponing costs a second read and a question to the user.

1. Finish the edits under way on that file, then prune **once**.
2. **Only the reported file.** Other bloated files are reported by the hook at start.
3. Section per file: `INDEX.md` → §A · `STATUS.md` → §B · `CHANGELOG.md` → §C · `map/*.md` → §D · paragraph lines → §E.
4. Bring it **under with some margin (~80% of the limit)**: right at the edge, the next write goes over again.
5. The Golden rule applies: things are moved, not lost. A CHANGELOG row only if the structure changes (topic split, entries archived).
6. All current, nothing to move without losing information → leave it, tell the user in one line, do not insist.

## At start (`PMAP BLOATED`)

The warning comes with an empty context, where pruning costs least. **It is not an authorization**: before carrying out the user's instruction, present the reported files and ask "housekeeping now, or go on with the task and postpone?". You ask because sometimes it cannot be done: map refactor open, urgent hotfix, `pmap/` with uncommitted changes from another session. If postponed: go on with the task, do not bring it up again every turn and do not open this file. On yes: §A-§E for each reported file.

Single goal: a **modular, indexed, token-efficient** pmap (Rules in SKILL.md). Growth rules per file:
- `INDEX.md` → always-on, read every session → must stay LEAN.
- `map/N-topic.md` → one file per topic; over the limit it is split into sub-topics.
- `STATUS.md` → current task only; everything else goes to `STATUS.archive.md`.
- `CHANGELOG.md` → APPEND-ONLY → **never pruned**; small live window + archive (2-tier).

## Limits in characters (the real ones live in `assets/housekeeping-check.ps1`)

| File | Limit | Over the limit → action |
|---|---|---|
| `INDEX.md` | ~4000 chars | PRUNE (§A) |
| `STATUS.md` | ~3000 chars | MOVE to `STATUS.archive.md` (§B) |
| `map/*.md` (each) | ~6000 chars | SPLIT into sub-topics (§D) |
| `CHANGELOG.md` | ~20000 chars | ARCHIVE the old part in `CHANGELOG.archive.md` (§C) |
| line in INDEX/STATUS/map | ~300 chars | REWRITE as `File.cs:line` + summary (§E) |
| `MAP.md`, `STATUS-NOW.md`, `STATUS-REF.md` present | — | MIGRATE to the modular layout (§D) |

Characters and not lines: the token cost follows characters; long lines slip past a limit counted in lines.

## Golden rule

NOTHING that helps **orientation** is lost: it is **MOVED**. Before deleting an entry from INDEX/STATUS, CHECK that its title-level row already exists in the CHANGELOG or in `STATUS.archive.md` with `Grep "uNN"` (or keyword/date) — **never read them whole**. If it is missing → append it first, then prune.

What lives where:
- **Structure** changed → `map/N-topic.md` (permanent).
- **Trace** of the update → title-level row in `CHANGELOG.md` (permanent, 1 row).
- **Work that is not current** (backlog, questions, ideas, Grow areas, closed tasks) → `STATUS.archive.md`.
- **Working detail** (Play verification, attempts, narrative) → `STATUS.md` as long as the task is alive; once the task is CLOSED+verified in Play it is **transient → discarded**, one pointer line stays in the archive. It does not go in the CHANGELOG.
- **Exception**: big decision to keep → `pmap/decisions/uNN.md`, linked from the CHANGELOG row.

Never touch product/scene files in a housekeeping task.

## §A — Pruning `INDEX.md`

- "📍 START HERE": 1-2 lines = current + next step. Inline history chain (Prev uN…uM) → DELETE it (it is in the CHANGELOG).
- Routing + ⬜/🟡/✅ coverage: **do NOT remove rows** (it is the compass); only shorten the descriptions.
- Target: ~3000 chars.

## §B — `STATUS.md` = current task only

- Stays in STATUS: §Current task, §Traps of the task, §Blockers. Nothing else.
- Everything else → `STATUS.archive.md`, in the right section (Backlog · Open questions · Ideas · Grow areas · Closed). Insert at the top of the section (newest-first), one line per entry.
- CLOSED tasks verified in Play → ONE line in §Closed: `date (uNN) — task — ✅ verified in Play — CHANGELOG uNN`. The verbose detail is discarded.
- `STATUS.archive.md` is not read whole: open it with `Read offset limit` on the section, or search it with `Grep`.

## §C — `CHANGELOG`: NEVER prune, two-level handling

- **APPEND**: read only the first ~5 lines (`Read offset=0 limit=5`), then an `Edit` anchored on the header: new entry right below it (newest-first).
- **SEARCH**: `Grep "uNN"` or `Grep "<keyword>"`. Grep IS the index.
- `CHANGELOG.md` = LIVE window (~15-20 entries) + header "> Append-only. Full history → `CHANGELOG.archive.md`."
- Over ~20000 chars: CUT the old entries and ADD them at the top of the archive (create it if missing). Do not change the text of the moved entries.
- Do NOT create a per-topic index nor shard the CHANGELOG by subject: with append + grep it does not pay off.

## §D — Splitting topics and migrating the old layout

**Topic over ~6000 chars** (`map/N-topic.md`):
1. Find the natural blocks. In Unity: topic 2.5 → one scene per file (`map/2.5.N-<scene>.md`); topic 3 → one critical system per file (`map/3.1-save.md`, `map/3.5-networking.md`…); elsewhere `###` subsections.
2. Each one → `map/N.M-subtopic.md`. The `map/N-topic.md` file stays as a mini-index of the topic (2-5 lines of pointers) or goes away if the routing is enough.
3. In INDEX one routing row per new file, coverage copied from the parent topic.

**Monolithic `MAP.md`** (earlier layout):
1. Read it once, section by section.
2. Each `## N. Title` → `map/N-title-kebab.md` (content moved, not regenerated); `## 2.5` and `### 3.6` → their own files (`map/2.5-scene-composition.md`, `map/3.6-vr-interaction.md`). Section over ~6000 chars → already split into sub-topics.
3. Apply §E while moving (paragraph lines → entry style; "Esempio:" blocks of the old template → removed).
4. INDEX: "Where" from `MAP.md §N` to `map/N-….md`.
5. Check with `Grep` that no `MAP.md §` is left in INDEX, `CLAUDE.md`, STATUS. Then delete `MAP.md`.
6. One row in CHANGELOG: "MAP.md split into map/".

**`STATUS-NOW.md` + `STATUS-REF.md`**: NOW → `STATUS.md`; REF → `STATUS.archive.md` (sections of the same name). Delete the two old files, update the pointers in INDEX/`CLAUDE.md`.

**After every layout migration** → `unity-project-mapper-setup` `references/reconfigure-protocol.md` §F: "Project map" rule (`Mappa progetto` in Italian files) in `CLAUDE.md` realigned to the template + `SessionStart`/`PostToolUse` hooks checked/installed. Automatic, report at the end.

## §E — Rewriting paragraph lines

Entry format: `` `Assets/Scripts/Core/SaveManager.cs:120` — what it does / why it matters (≤ ~120 chars) ``. For scenes/prefabs: `Scene › Object › Component.field → target`.
- A paragraph with several facts → several bullets, one per fact.
- Drop narrative ("we found out that…"), generic examples, repetitions of what the code says.
- A fact with no file? Keep it only if it is a rule/gotcha (Lessons/NOT touch topic) or a `🎮[RUNTIME]` fact, always in one line.

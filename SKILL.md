---
name: unity-project-mapper
description: >-
  Uses and maintains the `pmap/` architecture map of a Unity project: always-on INDEX + one file per topic in map/ + STATUS + CHANGELOG. Use it when the map exists, to CONSULT or UPDATE it: the task touches an unexplored topic (Grow), the architecture changed (new scene, manager, ScriptableObject, refactor), end of task with auto-update on, end-of-session handoff, or a `PMAP …` hook warning. Triggers: "read INDEX and continue", "update the map", «leggi INDEX e continua», «aggiorna la mappa». Map missing, to reconfigure or migrate → `unity-project-mapper-setup`. Not a Unity project → `project-mapper`.
compatibility: Works on its own with the file reading and editing tools. The guard hooks are optional and need Windows PowerShell 5.1 or bash (macOS, Linux, Git Bash). Optional too are the Play preflight (PowerShell only) and a Unity MCP server with the Editor open.
---

# Unity Project Mapper — use and maintenance

The `pmap/` map already exists: consult it and keep it current. **This file is an index**: the Rules always apply, the rest is opened only for the situation at hand ("What to do" table).

## Rules that always apply

They hold for every write in `pmap/`, even under the limits: the map is paid for every session.

1. **One topic = one file** in `map/N-topic.md`, from the first write. Over the limit → sub-topic `map/N.M-subtopic.md`, with its own row in INDEX: 2.5 → one file per scene, 3 → one per critical system.
2. **Limits in characters, never in lines**: INDEX ~4000 · STATUS ~3000 · topic ~6000 · CHANGELOG ~20000. Authoritative values: `assets/housekeeping-check.ps1`, which checks them.
3. **Dry entries**: `File.cs:line` (or `File.cs::Symbol` if the line changes often; in scenes and prefabs `Scene › Object › Component.field`) + **one line** of summary ≤ ~120 chars. Tables and bullets. A line over ~300 chars = a paragraph → rewrite it.
4. **STATUS = the current task only.** Everything else → `STATUS.archive.md`.
5. **Indexed**: every file in `map/` has a row in the INDEX routing. No orphan files.
6. **No duplicates**: a piece of information lives in one place; elsewhere, a pointer.
7. **A write is finished only when the file is under its limit.** Whoever writes prunes, right away and only that file. In `pmap/` use `Edit`/`Write`, not the shell: the hook sees only those.
8. **Everything in its own topic.** What you understand about the project (scene flow, managers, wiring, SOs) goes into the structural topic it belongs to. Lessons and quick-lookup hold only traps already paid for and "where is it" pointers.

The map describes what is there: no refactoring proposals, and what you cannot find is "Not found — ask the team", never made up.

## Language and Italian maps

Answer in the user's language. Write entries in the language the map already uses. Maps made by the earlier Italian version are valid as they are: keep their headings, do not translate them or add an English twin. "START HERE" = `DA QUI` · "Current task" = `Task corrente` · "To explore:" = `Da esplorare:` · `at end of task` = `a fine task` · `PMAP COVERAGE / OVERSIZE / BLOATED / UNINDEXED / LEGACY` = `COPERTURA / SFORATO / GONFIO / INDICE / VECCHIO`.

## What to do → what to open

| Situation | Action | Open |
|---|---|---|
| Getting oriented, resuming a task | §Consulting | — |
| The task touches a ⬜/🟡 topic · `PMAP COVERAGE` · end of task with `Auto-update: at end of task` | Grow on that topic only, without asking | `references/grow.md` |
| Architecture changed, ✅ topic no longer aligned | Targeted update of the touched file only | `references/grow.md` §Update |
| End of task with `Scene: on` | Check the scene list again | `references/grow.md` §Scene list |
| `PMAP OVERSIZE` (after a write) | Prune that file right away, without asking | `references/housekeeping-protocol.md` §On write + the section for that file |
| `PMAP BLOATED` (at start) | **Ask**: "housekeeping now, or go on with the task and postpone?" If postponed: do not bring it up again | On yes: `references/housekeeping-protocol.md` |
| `PMAP UNINDEXED` (at start) | Add the routing row at the first write (Rule 5) | — |
| Context running out · handoff requested | §Handoff | — |
| `🎮[RUNTIME]` entry | Only in Play, not in the code: enter Play and **dump the state before touching anything** | `assets/runcommand-template.md` |
| `pmap/MAP.md` or `STATUS-NOW/REF.md` | Earlier layout, valid: read MAP by section; it is split at the first housekeeping | `references/housekeeping-protocol.md` §D |
| Map missing · `PMAP LEGACY` · `PROJECT_MAP.md` · reconfigure · redo everything | Not here | skill `unity-project-mapper-setup` |
| Not a Unity project | Not here | skill `project-mapper` |

Of a long reference open **only the section** you need (`Grep` on the heading).

## Consulting

1. Read the whole `pmap/INDEX.md` before any code or scene file. If it exists both in the root and in `.claude/`, the most recent one counts: report the duplicate.
2. Open **only** the `map/N-topic.md` files the task touches. When in doubt one topic more, not all of them.
3. `STATUS.md` only when resuming a task. The other files: `Grep` only.
4. ⬜ or 🟡 = **not mapped yet**, not "does not exist": if you need it → Grow.

## End-of-session handoff

Context running out, or handoff asked by the user: do not explore, no Grow, no shell. The `context-guard` mod, if installed, triggers it by itself and enforces it (writes only in `pmap/` or to `HANDOFF.md` in the root; `Grep` only with an explicit `path`). Write only the handoff, in this order:

1. `STATUS.md` — current task, done, to do, files touched, and the **user's request left pending** in their own words.
2. `INDEX.md` › "START HERE" — one or two lines + the next step.
3. `CHANGELOG.md` — one row.

Rule 7 applies. `PMAP COVERAGE` during a handoff: do not write into the topics, the ones to explore go in `STATUS.archive.md` §Grow. Map missing → the handoff goes into `HANDOFF.md` in the root.

## References and assets

- `references/grow.md` — Grow, update, scene list, auto-update, marker criteria
- `references/housekeeping-protocol.md` — pruning on write and full housekeeping (§A–§E)
- `references/discovery-protocol.md` — exploration phases; Grow reads just one
- `references/unity-patterns.md` — Unity patterns to recognise
- `references/mcp-extraction.md` — scenes and wiring from the MCP server (only with `MCP: on`)
- `references/hook-setup.md` — hook installation (for the setup)
- `assets/housekeeping-check.ps1` · `.sh` (macOS, Linux) — the hook behind the `PMAP …` warnings
- `assets/preflight-play.ps1` — hook before every Play: at its `[preflight Play]` warning fix the environment first, then Play
- `assets/runcommand-template.md` — canonical form of `Unity_RunCommand`
- the other `assets/` — templates used by the setup

# STATUS template — two files

> `STATUS.md` = **the current task only** (limit ~3000 c). Everything else → `STATUS.archive.md` (never read whole: `Grep`, or `Read` of the single section).
> Entry style: one line per entry, `File.cs:line` where needed, no paragraphs. Kept apart from the architecture (`map/`): it changes at a different speed.
> Inline marker `🎮[RUNTIME]` = a fact that can be checked only in Play (legend in `INDEX.md`): if a task touches such an area, start from the runtime, not from grep.

=== STATUS.md ===

# STATUS — current task

> Updated: {{DATE}} · The rest (backlog, ideas, closed) → `STATUS.archive.md`

## Current task

- **Task**: {{TASK_DESCRIPTION}}
- **Spec/source**: {{SOURCE}}  (issue, doc — or "confirmed verbally on {{DATE}}")
- **State**: ⬜ / 🟡 in progress / ✅ done, to be tested in Play
- **Files / scenes touched**: `{{FILE}}`
- **Next step**: {{NEXT}}

## Traps — do not repeat

> Only if an approach failed. Leave out if empty.

- ⛔ {{FAILED_ATTEMPT}} → ✅ {{RIGHT_WAY}}

## Blockers

- {{BLOCKER}}

=== STATUS.archive.md ===

# STATUS — archive

> Never read whole. New entries at the top of the section (newest first), one line each.

## Backlog

- {{TASK}} — {{SOURCE}} — {{NOTES}}

## Open questions

> If a question blocks the current task, it goes in `STATUS.md` §Blockers, not here.

- {{QUESTION}}

## Ideas (not planned)

- {{IDEA}} — {{ONE_LINE_FEASIBILITY}}

## Map areas to explore (Grow)

- topic {{N}} ⬜/🟡 — expand it when a task touches {{AREA}}
- topic 2.5 — build-enabled scene `{{SCENE}}` not mapped

## Closed

- {{DATE}} (uNN) — {{TASK}} — ✅ verified in Play — CHANGELOG uNN

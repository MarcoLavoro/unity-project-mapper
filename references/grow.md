# Grow and Update — growing the map one topic at a time

Opened when the task touches a ⬜/🟡 topic, on a `PMAP COVERAGE` warning, at the end of a task with auto-update, or when the architecture changed. The Rules in SKILL.md apply.

## Why the `PMAP COVERAGE` warning exists

Measured on 14 projects: in Progressive mode the map grew almost only in lessons and quick-lookup (in one project 86% of the characters added in three weeks), while architecture and scene flow stayed 🟡 from the day of the seed. At the end of a task "what I learned" was noted down as a lesson and the structural topic was never touched. The hook now brings it up when you write STATUS, CHANGELOG, lessons or quick-lookup: that is when code and scenes are still in context.

## When to Grow

| Moment | What you do |
|---|---|
| During the task you need a ⬜/🟡 topic | Explore that topic **now** (steps below): you need it to work |
| End of task, or `PMAP COVERAGE` | For each topic listed ask yourself: "in this task, did I read or change code, scenes or assets belonging to it?" **Yes** → write what you already have in context. **No** → ignore |

At the end of a task you do not explore on purpose: you pour in what has already been read. It costs a few lines of writing, not another pass over the project.

During a handoff (context running out, end-of-session delivery) no Grow and no writing into the topics, not even on `PMAP COVERAGE`: the topics touched are noted in `STATUS.archive.md` §Grow and the next session pours them in.

## The steps

1. **That topic only.** Protocol phase to follow (open only that section of `discovery-protocol.md`: `Grep "^### N.M"` → `Read` with offset):

   | Topic | Phase | Topic | Phase |
   |---|---|---|---|
   | 1 Metadata | Phase 1 | 4 ScriptableObject | 3.3 |
   | 2 Scene flow | 2.1-2.4 | 5 Asset loading | Phase 4 |
   | 2.5 Scene composition | 2.5 | 6 Conventions | 5.1 |
   | 3 Architecture | 3.1, 3.2, 3.4-3.6 | 7 Lessons · 8 NOT touch | 5.2, 5.3 |
   | 3.6 VR & interaction | 3.7 | 9 Quick-lookup | none: pointers |

   Patterns to recognise → `unity-patterns.md`, only the section you need. With `MCP: on` and the editor open, scenes and wiring are read with `mcp-extraction.md`, not by parsing the YAML.
2. **Write** into `map/N-topic.md` (create it if missing), in entry style. Over ~6000 chars → sub-topic (a scene, a critical system).
3. **Close the file with the leftover line**: `To explore: 3.5 save system, audio · 3.6 DI`. It tells the next session where to pick up. Phase completed → remove the line.
4. **INDEX**: marker and **today's date** on the topic's row; a routing row for every new file. The date is updated at every write into the topic, even if the marker stays the same.
5. **CHANGELOG**: one row, `date (uNN) — topic — what changed in the map — task`. The detail (Play verification, attempts) lives in STATUS, not here. Big decision → `pmap/decisions/uNN.md` + a row with the link.
6. **STATUS** (current task only) and "START HERE" in INDEX. Areas left to explore (e.g. build-enabled scenes not mapped) → `STATUS.archive.md` §Grow.

Do not explore areas the task does not touch. ✅ topic → read it, do not explore it again.

## The markers

This table is the single source of the criteria: templates, discovery protocol and setup all point here.

| Marker | Means | Verifiable condition |
|---|---|---|
| ⬜ | Never explored | The `map/` file does not exist (no placeholder files) |
| 🟡 | Partial | The file exists and has the `To explore:` line (`Da esplorare:` in Italian maps) |
| ✅ | Phase carried out in full at the depth set in INDEX | No `To explore:` line |

🟡→✅ is earned by completing the phase, not because the file is long. Lessons, NOT touch and quick-lookup grow by accumulation: they stay 🟡 with the date, without the leftover line, and the hook does not count them. A 🟡 without the leftover line (maps born before this rule) → add it at the first Grow.

## What goes where

| You understood… | Topic |
|---|---|
| Which scenes exist, where the game starts, how you move from one to the other | 2 Scene flow |
| What is in a scene and how it is wired (`[SerializeField]`, references) | 2.5 Scene composition |
| Managers, singletons, DI, a critical system (save, audio, input, network) | 3 Architecture |
| Rig, hands, interactors, interaction layers | 3.6 VR & interaction |
| ScriptableObject types and who consumes them | 4 ScriptableObject |
| Resources, Addressables, bundles | 5 Asset loading |
| A mistake already paid for, with its cause | 7 Lessons |
| "X is in `File.cs:line`", with no explanation | 9 Quick-lookup |

If a lessons entry describes how a system works, it is in the wrong place: move it to topic 3 and leave only the trap in lessons.

## Targeted update

A change that a ✅ topic does not reflect: new scene → topic 2 · new Manager → topic 3 · new SO type → topic 4 · refactor → the topic touched. Update **only that file**, plus a row in CHANGELOG and the date in INDEX. Do not regenerate the map. An entry written as a paragraph that you touch → rewrite it in entry style.

## Scene list at end of task (only with `Scene: on`)

Read the Build Settings scene list again (`GetBuildSettings` or `EditorBuildSettings.asset`) and compare it with the topic 2 inventory and with the scenes mapped in 2.5.

- New build-enabled scene → add it to the inventory, bring 2.5 to 🟡 in INDEX, a line in `STATUS.archive.md` §Grow, tell the user.
- Scene removed or disabled → mark it obsolete in the inventory and in its 2.5 file.

Log the delta in CHANGELOG. It is cheap: only names and enabled flags, the scenes are not opened.

## Auto-update at end of task

`Auto-update: at end of task` in INDEX → once the work is complete do Grow/Update and the scene list check as above, and update STATUS + "START HERE" **without asking for confirmation**: the next session restarts with "read INDEX and continue". With `manual` or `on commit`: only on request, on detected drift or on `PMAP COVERAGE`.

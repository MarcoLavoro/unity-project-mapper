# Workflow rules — Unity project

> Rules on **how to work** (not on what to document). They go in the `CLAUDE.md` of the target project, NOT in the skill.
> Copy the block below into your `CLAUDE.md`, or ask `unity-project-mapper-setup` to append it (it does so only on request), translated if that file is in another language. If the `CLAUDE.md` already has equivalent rules, do not duplicate them: keep only the sections that are missing.
> Two have a deterministic twin in the hooks (`preflight-play.ps1`, `housekeeping-check.ps1`): the preflight before Play and, only if enabled with `-DraftsDir`, the drafts stale for 48 h. For the others the prose is all there is; where the hook exists, it is there to get the warning **read**, not to replace it.

---

## Preflight before every Play

Three checks before accepting a result:

- **Right project** — the open Unity instance is the one of the copy you changed. Source: last `WorkingDir:` line of `Editor.log`, **read from the tail** (the first occurrences are old sessions and give the opposite answer).
- **Compilation finished** — no `.cs` newer than `Library/ScriptAssemblies/Assembly-CSharp.dll`.
- **Right scene** — `Library/LastSceneManagerSetup.txt`.

If one of the three does not add up, the behaviour you saw is **not** evidence about the code: fix the environment, not the code.

## Dump before touching

Defect visible only at runtime → the **first** move is a snapshot of the state (fields, layers, hierarchy, actual values), with **zero changes**. No parameter is changed on the first round.

Touching before observing turns a diagnosis into a series of attempts, and every attempt costs a round of Play.

## Sources

- **Logs**: `Editor.log`, filtered by the project's log prefix and read from the tail of the file. The MCP console is **confirmation, not proof**: when it is blind it returns nothing, which does not mean "no errors".
- **CHANGELOG**: never `Read`, only `Grep` for the entry id.
- **Map**: `pmap/INDEX.md` to get oriented, not the whole folder. On files already mapped, targeted reads with `offset`/`limit`, once only.

## Internal documentation before people

Before drafting a request to the team: text search in the project documentation — if it answers, it ends there. Draft not sent within 48 h → reconsider it or throw it away.

## Anti-correction gate

Before **building** something that is not in a spec or an explicit request (scenes, scripts, prefabs, bootstrappers, systems): stop, describe what you would create and why, confirm. Ambiguous spec → ask which reading holds, do not pick one and go on. Exception: obvious, reversible micro-changes inside a task already agreed.

Principle: **spec-grounded defaults** — the default is what the documentation says, not what looks convenient.

## Stop-to-test

When a piece of work becomes **testable by the user**, stop and let them try it, saying what to test and how (steps, scene, expected inputs). Early feedback costs less than a late change of course.

---

*Kept apart from the mapping on purpose: the architecture (map) is stable, the workflow cuts across every task.*

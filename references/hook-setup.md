# pmap guard hooks — installation and portability

For the setup and the reconfiguration (`unity-project-mapper-setup`), not for daily maintenance. Whoever uses the map does not need to read it: the `PMAP …` warnings already say what to open.

## What there is and where the logic lives

| File (in `assets/`) | What it is |
|---|---|
| `housekeeping-check.ps1` | The guard script for Windows (PowerShell 5.1). Limits and warning texts live here: one place only. |
| `housekeeping-check.sh` | The same script for macOS, Linux and Git Bash: same limits, same warnings. They are two files so nobody has to install PowerShell outside Windows; whoever changes a limit changes it in both. |
| `pmap-guard-hook.json` | The `hooks` block to copy into the project's `settings.local.json`. It holds no logic. |

The script has two modes, and never blocks (it always exits 0 and only writes a warning into the context):

| Mode | Event | Looks at | Warnings |
|---|---|---|---|
| default | `SessionStart` | the whole `pmap/` | `PMAP BLOATED`, `PMAP UNINDEXED`, `PMAP LEGACY` |
| `-TouchedFile` | `PostToolUse` on `Edit`/`Write` | only the file just written | `PMAP OVERSIZE`, `PMAP COVERAGE` |

It finds `pmap/` by itself in `<root>/.claude/pmap`, `<root>/.opencode/pmap` and `<root>/pmap` (if there is more than one: the one with the most recent `INDEX.md`). It reads file names, coverage markers and dates, not headings: maps written in Italian are checked the same way.

## Consent: one rule only

The hook changes the project's `.claude/settings.local.json` and runs a script every session: it needs an explicit yes from the user, asked **once**.

- **Hook missing** (first setup, or §F of `reconfigure-protocol.md`): ask, explaining in one line what it does. No → do not insist and do not ask again; write in the report how to turn it on later.
- **Hook already present** (even with a broken path or `<PATH>` never replaced): consent has already been given. Repair it without asking and say so in the report.
- **Non-interactive session** (`-p`, subagent, background): install nothing. Repairing an existing block is allowed.

## Installation

1. **Find the real `assets/` folder.** It is the one next to this `references/`: use the actual path you read this file from. Do not assume it is in `<ProjectRoot>/.claude/skills/`: the skill can be installed in the user's home or by a plugin.
2. **Copy the `hooks` block** of `assets/pmap-guard-hook.json` into `<ProjectRoot>/.claude/settings.local.json` (not into `settings.json`: absolute paths belong to the machine and are not committed). If the file already exists → append each element to the `SessionStart` and `PostToolUse` arrays, without touching what is there. `_comment` is not copied.
3. **Replace the placeholders**:
   - `<PATH>` → absolute path of `assets/`, with `/` slashes on Windows too (`C:/Users/me/.claude/skills/unity-project-mapper/assets`). The command goes through a shell: `\` would have to be doubled in the JSON and breaks easily.
   - `<PMAP>` → absolute path of `pmap/` in POSIX form without the leading slash: `C:\Projects\App\pmap` → `Edit(//c/Projects/App/pmap/**)`; `/home/me/app/pmap` → `Edit(//home/me/app/pmap/**)`. Do not use `**/pmap/**`: it resolves from the current folder and, if the session starts from a subfolder, the hook stays silent.
4. **Check**: the JSON loads (`python -m json.tool .claude/settings.local.json`) and the command, run by hand from the project root, exits 0 with empty output or with one JSON line containing `PMAP …`.
5. `SessionStart` applies from the next session; `PostToolUse` normally right away.

The two `PostToolUse` handlers are intentional: the `if` field accepts a single rule, and it is there so the script does not run for every file written outside `pmap/`.

## macOS and Linux

Same block, only the command changes:

```json
"command": "bash \"<PATH>/housekeeping-check.sh\""
"command": "bash \"<PATH>/housekeeping-check.sh\" --touched-file"
```

The script uses only basic tools (`awk`, `sed`, `tr`, `wc`, `find`, `sort`, `grep`); if `jq` is there it uses it to read the hook JSON, otherwise it manages on its own.

State of the tests (December 2026), plainly:
- `housekeeping-check.sh` was tested with Git Bash on Windows, on the same cases as the `.ps1` and with the same results. It was **not** tested on a real macOS or Linux: it avoids GNU-only options and bash 4 features, but the first installation on those systems should be verified with step 4.
- `housekeeping-check.ps1` was tested with Windows PowerShell 5.1. It was not tested with PowerShell 7 (`pwsh -NoProfile -File …`).
- Without `jq`, a path the hook receives with characters in `\uXXXX` form is not recognized and `--touched-file` stays silent for that file.

## Options

- **Do not repeat the warning after a compaction**: add `"matcher": "startup|resume|clear"` next to `"hooks"` in the `SessionStart` element. Without `matcher` the hook runs for every source (`startup`, `resume`, `clear`, `compact`, `fork`).
- **Stale drafts** (off unless you ask for it): if the project has a folder of drafts to send (requests to the team, mail, tickets), add `-DraftsDir "<folder relative to the root>"` to the `SessionStart` command (bash: `--drafts-dir`). At start it reports `STALE DRAFTS` for files idle for more than 48 hours; `-DraftsMaxHours <hours>` (bash: `--drafts-max-hours`) changes the limit.
- **Skill installed inside the project** (`.claude/skills/`): the Claude Code documentation describes a form without an absolute path, `"command": "powershell.exe"` with `"args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "${CLAUDE_PROJECT_DIR}/.claude/skills/unity-project-mapper/assets/housekeeping-check.ps1"]`. It only applies in that case and we have not tested it in a real session (to be verified, Dec 2026): the default stays `<PATH>`.

## Limits

- The hook sees writes made with `Edit` and `Write`. A `pmap/` file written from the shell is not checked: that is why the skill asks to write the map with the editing tools.
- It never blocks: if the script fails, the session goes on without a warning. The skill's rule still stands (whoever writes, prunes).
- Characters are counted as UTF-16 units (as PowerShell does). The limits are loose: a difference of a few characters between the two scripts does not change the behaviour.

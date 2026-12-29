<p align="center"><img src=".github/banner.svg" alt="unity-project-mapper: Uses and updates the map of a Unity project" width="100%"></p>

<p align="right"><b>English</b> · <a href="README.it.md">Italiano</a></p>

# unity-project-mapper

**Claude already knows where scenes, managers, prefabs and ScriptableObjects are.** It reads a short map of the Unity project, opens only the part it needs and updates it while it works.

> [!IMPORTANT]
> This skill **uses** the map. To **create** it you also need [`unity-project-mapper-setup`](https://github.com/MarcoLavoro/unity-project-mapper-setup): install them together. For non-Unity projects there is [`project-mapper`](https://github.com/MarcoLavoro/project-mapper).

## Why Unity gets its own skill

In Unity, half of the architecture isn't in the code: it's in scenes, prefabs and fields wired in the Inspector. Reading those files every session is expensive. The map keeps the result in a few lines:

```text
Scene › Object › Component.field
```

## How it works

```mermaid
flowchart LR
    A[New session] --> B[INDEX.md]
    B --> C[Only the topic it needs]
    C --> D[Work on code and scenes]
    D --> E{Unmapped area?}
    E -- yes --> F[Adds that topic]
    F --> B
```

- **One file per topic.** A critical scene or an important system can have its own.
- **Declared coverage.** ✅ explored, 🟡 partly, ⬜ not mapped yet (which doesn't mean "doesn't exist").
- **Short files.** Each file has a limit in characters. An optional check warns when it's exceeded, and never blocks.

## Unity extras

| Feature | What it does |
|---|---|
| `🎮[RUNTIME]` entries | Mark what only shows in Play mode: Claude captures the state first, then changes things |
| Pre-Play check | Warns if the Editor has another copy of the project open, if scripts weren't recompiled, or if the scene isn't the expected one |
| Reading from the Editor | If a Unity MCP server is connected, scenes and wiring are read from there instead of from the YAML files |

All of them are optional.

## Installation

You need both skills, side by side. The commands are the same on Windows (PowerShell), macOS and Linux:

```bash
git clone https://github.com/MarcoLavoro/unity-project-mapper "$HOME/.claude/skills/unity-project-mapper"
git clone https://github.com/MarcoLavoro/unity-project-mapper-setup "$HOME/.claude/skills/unity-project-mapper-setup"
```

Then open a new Claude Code session. To have it in one project only, use `.claude/skills/` inside the project instead of `$HOME/.claude/skills/`.

To update it: `git -C "$HOME/.claude/skills/unity-project-mapper" pull`. The folder must keep the name `unity-project-mapper`.

> [!NOTE]
> The skill's instructions are in English; Claude answers in the language you write in. The phrases below have not been tested one by one: the tests used other requests, in Italian ([see the results](#tests)).

## How to use it

Once `unity-project-mapper-setup` has created the map:

- "read INDEX and continue"
- "this area isn't mapped"
- "update the map"
- "prepare the handoff": at the end of a session it writes what's done, what's missing and where to pick up

## Tests

**First request**, on a made-up Unity project: a question about an area the map doesn't cover yet.

| What Claude did | Without the skill | With the skill |
|---|---|---|
| Answered the question | 3 out of 3 | 3 out of 3 |
| Saved the answer in the map, as a new topic | 0 out of 3 | **3 out of 3** |
| Updated the index, the status and the change log | 0 out of 3 | **3 out of 3** |

The first time costs about twice as much, because Claude also writes the topic. The next session finds it already there.

**Second request, where it didn't help:** fix a power-up that lasts too long. The skill has a rule for this, "observe in Play first, then change", but it **never started (0 out of 3)**. With and without it, Claude changed the code straight away and said it hadn't tried it in Play. For this kind of bug, call it by name: `/unity-project-mapper`. That was not tested.

**Does it start by itself?** 3 times out of 3 in the first request, 0 out of 3 in the second.

> [!NOTE]
> These tests are small on purpose, so as not to burn tokens: 3 runs with the skill and 3 without for each case, with Sonnet, on made-up projects and requests in Italian. They are a hint, not proof. The scores came from an automatic judge and were then checked against the answers and the files. Claude had no terminal in these runs and the Unity Editor was not involved. Run on 29 December 2026 with Claude Code 2.1.358 on Windows.

## What's inside

| Folder | Contents |
|---|---|
| [`SKILL.md`](SKILL.md) | The rules and the "what to do, what to open" table |
| [`references/`](references) | How to explore a Unity project, grow and prune the map, use MCP |
| [`assets/`](assets) | File templates, the size check and the pre-Play check |

## Requirements and limits

- The skill has no dependencies. The size check needs Windows PowerShell 5.1 or bash, the pre-Play check needs PowerShell.
- Maps written in Italian by earlier versions keep working: they are not translated.
- Unity has deprecated the MCP server bundled with the Editor (`com.unity.ai.assistant`) in favour of its CLI. The skill also works without MCP.
- The pre-Play check reads undocumented internal Unity files: if their format changes, it stays silent.
- This version hasn't been tested with a real Editor yet, nor on macOS or Linux.

## The other skills

| Skill | What it does |
|---|---|
| [`cleanup-discipline`](https://github.com/MarcoLavoro/cleanup-discipline) | End-of-task cleanup and a secret check on commits |
| [`precision`](https://github.com/MarcoLavoro/precision) | A source for every fact, no "it works" without running it |
| [`project-mapper`](https://github.com/MarcoLavoro/project-mapper) | Uses and updates the map of a project |
| [`project-mapper-setup`](https://github.com/MarcoLavoro/project-mapper-setup) | Creates the map of a project |
| [`unity-project-mapper-setup`](https://github.com/MarcoLavoro/unity-project-mapper-setup) | Creates the map of a Unity project |
| [`doc-distiller`](https://github.com/MarcoLavoro/doc-distiller) | From PDF, Word, Excel and images to specs with their sources |
| [`workflow-audit`](https://github.com/MarcoLavoro/workflow-audit) | Measures where the tokens go in your sessions |
| [`workflow-principles`](https://github.com/MarcoLavoro/workflow-principles) | Twelve rules for setting up your work |

## License

Copyright (c) 2026 MarcoLavoro. [PolyForm Strict 1.0.0](LICENSE.md): you may use the skill for noncommercial purposes. You may not redistribute it, modify it or create derivative works.

Independent project, not affiliated with Unity Technologies. "Unity" is a trademark of its respective owners.

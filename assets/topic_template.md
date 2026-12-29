# Topic template — one file per topic in `map/`

> Each block below (between the `=== map/… ===` lines) becomes **a separate file** in `pmap/map/`. Never a single file.
> Create only the files of the topics you explored; the others stay ⬜ in INDEX without a file (never a placeholder file).
> Topic explored in part (🟡) → last line of the file: `To explore: <missing sub-phases>`. Remove it when the phase is complete (✅).
> **Entry style** (mandatory): `` `File.cs:line` — summary ≤ ~120 c `` (for scenes/prefabs: `Scene › Object › Component.field`). Tables and bullets, no paragraphs, no generic examples.
> **Limit ~6000 c per file**: over it → sub-topic `map/N.M-name.md` + routing row in INDEX.
> Header of every file: `# N · Title` + one line `> Updated: {{DATE}} · Routing → ../INDEX.md`.
> New map: headings as below, entries in the user's language. Map that already exists: keep its headings.
> `🎮[RUNTIME]` = a fact that can be checked only in Play: mark it inline, do not guess it from the code. `[?]` = uncertain reference.
> **Secrets**: never copy sensitive string values (URLs with a token, keys) → `[value omitted: possible secret]`. The map ends up in git.

=== map/1-metadata.md ===

# 1 · Metadata

| Field | Value |
|---|---|
| Unity version | {{UNITY_VERSION}} ({{LTS_OR_NOT}}) |
| Render pipeline | {{RENDER_PIPELINE}} |
| Input system | {{INPUT_SYSTEM}} |
| Target platforms | {{TARGET_PLATFORMS}} |
| Product / bundle version | {{PRODUCT_NAME}} · {{BUNDLE_VERSION}} |

Packages that change how you work (not all of them):
- `{{PACKAGE}}` {{VER}} — {{ROLE}}

Embedded packages (project code under `Packages/`, not upstream):
- `Packages/{{NAME}}/` — {{WHAT_IT_HOLDS}}

=== map/2-scene-flow.md ===

# 2 · Scene flow / inventory

- Entry scene: `{{ENTRY_SCENE_PATH}}`
- Scene loading: `{{File.cs}}:{{LINE}}` — {{API_OR_WRAPPER}} · {{CONVENTION}}

Boot (one line per step, arrows):
- `{{Scene}}.unity` → `{{Manager}}.{{Init}}` → `{{LOAD_API}}("{{NEXT}}")`

| Scene | Path | Role (one line) | In build |
|---|---|---|---|
| {{SCENE}} | `{{PATH}}` | {{ROLE}} | {{YES_NO}} |

=== map/2.5-scene-composition.md ===

# 2.5 · Scene composition  *(only if Scene mapping = on; otherwise `n/a` in INDEX, no file)*

> **Build-enabled** scenes only, **critical objects** only (managers, UI roots, wiring hubs): never a dump of all the GameObjects. Through MCP if on (`references/mcp-extraction.md`), otherwise by parsing the YAML.
> One `## Scene` block per mapped scene. File over ~6000 c → one file per scene `map/2.5.N-<scene>.md` (this one stays as a mini-index scene → file).

## `{{SCENE_PATH}}`

Tree (relevant objects, ~15 lines at most):
```
{{GAMEOBJECT_TREE}}
```

| Object | Component | Field | → Target |
|---|---|---|---|
| {{OBJ}} | {{COMPONENT}} | `{{FIELD}}` | {{TARGET_OBJ_OR_ASSET}} |

=== map/3-architecture.md ===

# 3 · Architecture

Patterns in the stack (most pervasive first; one line each):
- {{PATTERN}} — layer {{WHERE_IT_WORKS}} — `{{File.cs}}`

Cross-scene managers (`DontDestroyOnLoad`), in init order:

| # | Manager | `file:line` | Role (one line) | Depends on |
|---|---|---|---|---|
| 1 | {{NAME}} | `{{FILE}}` | {{ROLE}} | {{DEPS}} |

DI *(only with VContainer/Zenject)*: composition root `{{File.cs}}:{{LINE}}` · sub-scope `{{SUBSCOPE}}`

| Type | Lifetime | Notes |
|---|---|---|
| {{TYPE}} | {{LIFETIME}} | {{NOTES}} |

Critical systems (one per line; if one grows → `map/3.N-name.md`):
- 3.1 Save: `{{FILE}}:{{LINE}}` — {{STRATEGY}} · trigger {{WHEN}} · runtime path `{{PATH}}`
- 3.2 Input: `{{FILE}}` — {{LEGACY_NEW_HYBRID}} · action map `{{PATH}}`
- 3.3 Audio: `{{FILE}}` — {{MANAGER_POOLED_FMOD}} · mixer `{{PATH}}`
- 3.4 UI: `{{FILE}}` — {{UGUI_UITOOLKIT}} · {{PATTERN}}
- 3.5 Networking: `{{FILE}}` — {{NONE_NGO_MIRROR_PHOTON}} · {{TOPOLOGY}}

=== map/3.6-vr-interaction.md ===

# 3.6 · VR & interaction  *(only if XR is detected; otherwise `n/a` in INDEX, no file)*

> SDK-agnostic fields: what counts is the input→gameplay mechanics, not the SDK.

- XR rig / camera: `{{PREFAB_OR_SCENE}}` — {{LOADER}} · tracking origin {{ORIGIN}}
- Hand system: `{{FILE}}` — {{SKELETON}} · colliders/capsules come from {{SOURCE}} {{🎮[RUNTIME]_IF_ONLY_IN_PLAY}}
- Interaction tools: {{POKE_RAY_GRAB_DIRECT}} — `{{FILE}}`
- Input → gameplay: `{{FILE}}:{{LINE}}` — {{HOW_INPUT_BECOMES_ACTION}}
- Fragile couplings: `{{FILE}}:{{LINE}}` — {{HARDCODED_NAMES_RUNTIME_ASSUMPTIONS}}

=== map/4-scriptable-objects.md ===

# 4 · ScriptableObject types

| Type | `file` | Asset menu | N assets | Purpose (one line) |
|---|---|---|---|---|
| {{TYPE}} | `{{FILE}}` | {{MENU}} | {{N}} | {{PURPOSE}} |

=== map/5-asset-loading.md ===

# 5 · Asset loading

| Strategy | State | Where (`file` / folder) | Notes (one line) |
|---|---|---|---|
| Resources | {{N_ASSETS}} | `Assets/Resources/` | {{NOTES}} |
| Addressables | {{ACTIVE_OR_NOT}} | `{{PATH}}` | {{GROUPS_PROFILES}} |
| AssetBundles | {{USED_OR_NOT}} | `{{FILE}}` | {{NOTES}} |
| Streaming / remote | {{USED_OR_NOT}} | `{{FILE}}` | {{NOTES}} |

=== map/6-conventions.md ===

# 6 · Conventions

- ScriptableObject: {{SUFFIX_PATTERN}}
- Prefab: {{PREFIX_PATTERN}}
- Server/Client split · partial · namespace: {{CONVENTION}}

Folders (first level under `Assets/` only, one line each):
- `Assets/{{DIR}}/` — {{PURPOSE}}

=== map/7-lessons.md ===

# 7 · Lessons / gotcha

> Traceable facts only. `[Inferred]` if deduced from the code (quote the evidence). One line each.

- `{{FILE}}:{{LINE}}` — {{LESSON}}

=== map/8-not-touch.md ===

# 8 · Things to NOT touch

- `{{PATH}}` — {{REASON}}

=== map/9-quick-lookup.md ===

# 9 · Quick-lookup "where is..."

| Looking for | Go to |
|---|---|
| Application entry point | `{{FILE}}` + scene `{{ENTRY_SCENE}}` |
| Adding {{FEATURE_TYPE}} | {{ONE_LINE_PATTERN}} |
| Changing scene | `{{SCENE_LOAD_API}}` |
| Global event (pub/sub) | `{{EVENT_SYSTEM}}` |
| Save / load | `{{SAVE_API}}` |
| Balancing config | `{{CONFIG_ASSET_PATH}}` |
| HUD / gameplay UI | `{{UI_FOLDER}}` |
| Player input | `{{INPUT_HANDLER}}` |
| Spawn / pooling | `{{POOLING_API}}` |
| Cheat / debug | `{{DEBUG_FOLDER}}` |

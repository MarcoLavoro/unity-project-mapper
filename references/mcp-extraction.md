# MCP Extraction — reading the project from the editor instead of from the files

Opened when INDEX says `MCP: on` ("MCP" question of the setup) **and the Unity Editor is open** with an MCP server connected. In that case prefer the MCP tools to parsing the `.unity`/`.prefab`/`.asset` files: the Editor has already resolved the references, so no `fileID→name→guid→asset` chain, no parsing errors, no raw guids in context.

MCP is an accelerator, not a requirement: without a server, or with the editor closed, the whole mapping is done from files (`references/discovery-protocol.md`; for scenes, Branch B of phase 2.5).

## Which Unity MCP server

The tool names in this file (`Unity_ManageEditor`, `Unity_ManageScene`, …) are those of the server that the templates of this system register as **`unity-mcp`**: the in-Editor MCP server of the `com.unity.ai.assistant` package. In Claude Code the full name of a tool is `mcp__<server name>__<tool>`, hence `mcp__unity-mcp__Unity_ManageEditor`. Three things depend on that name: the calls, the permission allowlist in the settings and the `matcher` of the `assets/preflight-play.ps1` hook.

- **That server is deprecated.** Unity has deprecated the in-Editor MCP server of `com.unity.ai.assistant` in favour of the **Unity CLI**, which has its own MCP mode (`unity pipeline install`, then `unity mcp configure claude`) and direct commands (`unity command`, `unity eval`). To drive a running editor the CLI requires Unity 6.0 LTS or later. Migrating is the user's decision, to be taken once the task is closed (`assets/runcommand-template.md`, prohibition 5).
- **The tool names of the CLI server are not documented** — to be verified (Dec 2026). Do not assume they are the same: look at the session's tool list and map them by function (editor state · scene hierarchy · components of an object · build settings · code execution). If the names change, the allowlist and the hook matcher must be updated too.
- **Other Unity MCP servers** (third-party) have their own names and parameters: same rule, map by function reading the tool descriptions.
- **No Unity tool in the session** → MCP not available: parse the files. Do not propose installations halfway through a task; the `MCP: on/off` choice stays with the user (`unity-project-mapper-setup`, reconfiguration §D).

## Pre-check: is MCP really available?

```
Unity_ManageEditor (Action: GetState)
```
- `success: true` + `IsPlaying`/`ApplicationPath` present → MCP active, go on.
- Error / no answer → MCP NOT available. Fall back to parsing the files. Do not stop.

Note: if `IsCompiling: true` or `IsUpdating: true`, wait or retry — data can be inconsistent during compilation.

## MCP tools → discovery phases

| You need | MCP tool | Token notes |
|---|---|---|
| Metadata + asset taxonomy (Phases 1–2) | `Unity_GetProjectData` with `maxOutputChars`, `maxAssetItems`, `maxTaxonomyDepth` | **Built-in budget**: it truncates by itself ("Showing N of M"). Start low (e.g. `maxTaxonomyDepth:2`) and widen only if needed |
| Active render pipeline (phase 1.2) | `Unity_RunCommand` logging `GraphicsSettings.currentRenderPipeline` | `null` = Built-in. From the editor it is the certain answer; from files it is a clue |
| Scene structure (phase 2.5) | `Unity_ManageScene` (Action: `GetHierarchy`, `Depth: N`) | Resolved names, **zero guids**. Use a low `Depth` (1–2) to get oriented, full only on a critical scene |
| Scenes active in the build | `Unity_ManageScene` (Action: `GetBuildSettings`) | Replaces reading `EditorBuildSettings.asset`. With Unity 6 Build Profiles the effective list may be the active profile's (phase 2.2) |
| `[SerializeField]` wiring (phase 2.5) | `Unity_ManageGameObject` (action: `get_components`, `include_non_public_serialized: true`) | **The key point**: it returns the private serialized fields already resolved. ONLY on critical objects |
| Finding objects by name/tag | `Unity_ManageGameObject` (action: `find`) | To locate the critical objects before extracting their components |
| Managers/Singletons, scripts | `Unity_Grep` / `Unity_FindInFile` | MCP equivalent of grep in the code |

## Extracting the wiring — discipline (CRITICAL for tokens)

`get_components` is **1 call per object**. Without discipline = blowout.

1. **Critical scenes only**, decided with the user (not all of them). For VR/UI: the scene(s) with WorldSpace canvases, gaze, interactors.
2. **Critical objects only** inside the scene: first `GetHierarchy(low Depth)` to see the tree, then `find`/`get_components` ONLY on the nodes that matter (UI root, managers, wiring hubs). Never a dump of all the GameObjects.
3. **Cap the wiring table**: the fields pointing at something meaningful (other objects/assets), not every primitive.
4. **Mark the uncertain ones** with `[?]` if the reference is not clear.

## Advanced option: digest computed in the editor

For large scenes, instead of N `get_components` round-trips, run ONE command that walks the scene INSIDE Unity and returns a compact digest already filtered (compute-at-source, as `GetProjectData` does for assets):

```
Unity_RunCommand  →  editor routine that emits only:
  "Object → Component → [SerializeField] field → resolved target"
  for the MonoBehaviours with cross-object references only.
```

Advantage: 1 call, distilled output, no streaming of raw component JSON. Use it when the scene has many objects and per-object parsing would cost too much. Write the command starting from `assets/runcommand-template.md` (mandatory class form and prohibitions already paid for): if you cannot build it safely, stay on targeted `get_components`.

## Snapshot → commit (the map is the cache)

Generate the wiring through MCP **once** (editor open), then **write it into topic 2.5** (`map/2.5-scene-composition.md`, or the scene's file `map/2.5.N-<scene>.md`), in entry style: one table row per connection. Future sessions — even with the editor closed, even in CI — read the map and extract nothing again. The MCP cost is one-time; the committed map pays it back.

## Limit: `Unity_Grep` searches only under `Assets/`

`Unity_Grep` / `Unity_FindInFile` do NOT see `Packages/`. For **external** (upstream) packages that is fine: they are not mapped anyway.

**Conditional exception** — only if phase 1.3.bis found an **embedded local package** (folder under `Packages/` with a `package.json`, project code): that code must be mapped but the MCP grep does not find it. In that case, and **only** in that case, use filesystem grep/read to search inside `Packages/<embedded-name>/`. If there are no embedded packages (the normal case), ignore `Packages/` altogether.

## ⚠️ Secrets in serialized values — do NOT copy them into the map

`get_components(include_non_public_serialized:true)` returns **the values of string fields too**, which can hold secrets: URLs with a token (`...&token=...`), API keys, private endpoints, credentials. Already seen: a serialized URL field holding a download link with its access token.

Rules for topic 2.5:
- Document the **reference** fields (field → target object/asset) and the structural primitives (bool/enum/int that explain the behaviour).
- **Do NOT copy** string values that may be a secret/URL with a token/key. Write `[value omitted: possible secret]` or the field name without the value.
- The map is often **committed**: everything you write there ends up in git. Treat string values as potentially sensitive.

## What NOT to do

- ❌ Printing every GameObject/guid of a scene. Claude does not need the guids, it needs the names.
- ❌ `GetHierarchy(Depth: -1)` on a huge scene to "see everything".
- ❌ `get_components` in a loop over hundreds of objects.
- ❌ Copying sensitive string values (URLs with a token, keys) into the committed map.
- ❌ Using MCP for data the map already holds (it is already the cache).

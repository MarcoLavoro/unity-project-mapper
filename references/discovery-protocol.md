# Discovery Protocol

Step-by-step protocol to map a Unity project from scratch. The phases are in order of importance: if your token budget is small, stop earlier.

> **Long file: do not read it whole.** Find the phase with `Grep` on the heading (`^## Phase 2`, `^### 3.5`) and `Read` with `offset` from that line to the next heading. Which phases your depth runs → table in Phase 6.

**Where to write**: `§N` = topic N = file `map/N-….md` (one file per topic, never a single `MAP.md`). "Phase N" and the `### N.M` headings are instead the **phases** of this file. Every write follows the Rules in SKILL.md: `File.cs:line` style + one line, limits in characters (topic ~6000 chars → sub-topic). The ✅/🟡/⬜ coverage lives only in the routing of `INDEX.md`, not in the `map/` files.

## Index: phase → topic

Phases and topics have similar but not equal numbers. Where people get it wrong: **phase 3.6 is DI** and writes into topic 3; **topic 3.6 is VR** and comes from phase 3.7. The phase numbers are not changed, because the `To explore:` lines (`Da esplorare:` in Italian maps) of maps already generated quote them: to avoid mixing them up, always write "phase" or "topic" before the number.

| Heading (for `Grep`) | When | Writes into topic |
|---|---|---|
| `## Pre-flight check` | always | — |
| `## Phase 0` Seed | Mode Progressive | 1 ✅ · 2 🟡 |
| `## Phase 1` (1.1–1.4, 1.3.bis) | always | 1 Metadata |
| `### 2.1` – `### 2.4` | 2.1–2.3 always · 2.4 Standard+ | 2 Scene flow |
| `### 2.5` | Deep, or Scene mapping on | 2.5 Scene composition |
| `### 3.1` `### 3.2` `### 3.4` `### 3.5` | 3.1 always · the rest Standard+ | 3 Architecture |
| `### 3.3` | Standard+ | 4 ScriptableObject |
| `### 3.6` DI | Standard+, if there is a DI framework | 3 Architecture (DI block) |
| `### 3.7` VR | if phase 1.3 detects XR | **3.6** VR & interaction |
| `## Phase 4` (4.1–4.4) | 4.1–4.2 always · 4.3 Standard+ · 4.4 Deep | 5 Asset loading |
| `### 5.1` | Standard+ | 6 Conventions |
| `### 5.2` · `### 5.3` | Standard+ | 8 NOT touch · 7 Lessons |
| `## Phase 6` | always | creates `pmap/` · depth → phases table |

## Pre-flight check

Before starting:

```
Does an Assets/ folder exist?           → it is a Unity project
Does a ProjectSettings/ folder exist?   → confirmed
Does Packages/manifest.json exist?      → read the packages in use
Does pmap/INDEX.md already exist in the root or in .claude? → STOP: the map is already there
```

If one of the first 3 is missing, it is not a valid Unity project. Confirm with the user before going on.

If the map is already there, discovery is not redone: work with the `unity-project-mapper` skill (reading, Grow). To redo it from scratch or move it → `../unity-project-mapper-setup/references/reconfigure-protocol.md`.

---

## Phase 0 — Seed (Progressive mode only)

If the user chose **Mode: Progressive** ("Full or Progressive map" question of the setup), do NOT run the whole discovery. Generate a **minimal skeleton** and let it grow with the tasks.

**Seed = the minimum to find your way:**
- Phase 1 complete (metadata — very low cost, high value)
- Phase 2.1 (list of scenes) + 2.3 (entry scene / boot)
- All other topics → **⬜ in INDEX, no file**: the `map/` file is born at the first Grow. Never a placeholder file: a topic with two lines marked 🟡 looks explored and will never be picked up again
- Markers after the Seed: topic 1 ✅ · topic 2 🟡, and the file closes with `To explore: 2.2 build settings · 2.4 loading flow`

Then STOP. Do not explore §3 Architecture, §4 SO, §5 Assets, §2.5 Scene Composition until a task touches them.

### Grow mode — incremental growth

When a later task touches a ⬜/🟡 topic, **only that topic** is explored: steps, topic → phase table and marker criteria in `grow.md`. A ⬜ topic = "not looked at yet", NOT "does not exist": do not conclude "the project has no networking" from a ⬜ §3. ✅ topic → read it, do not explore it again.

If the user chose **Full**, skip Phase 0 and go on with the complete discovery (Phase 1→6 according to depth).

---

## Phase 1 — Project Metadata

Always run, in Quick mode too. Very low cost, high information value.

### 1.1 Unity version
- File: `ProjectSettings/ProjectVersion.txt`
- Extract: `m_EditorVersion` (e.g. `6000.3.5f1` = Unity 6.3; `2022.3.x` = Unity 2022 LTS)
- Note whether it is LTS: in Unity 6, 6.0 (`6000.0`) and 6.3 (`6000.3`) are. For the others do not infer it from the number: if you do not know, write `LTS: to be verified`

### 1.2 Render pipeline
Three signals, from the cheapest to the most reliable:

1. **Package** in `Packages/manifest.json`: `com.unity.render-pipelines.universal` → URP installed · `com.unity.render-pipelines.high-definition` → HDRP installed. Installed does not mean active.
2. **Assigned asset**: in `ProjectSettings/GraphicsSettings.asset` and `ProjectSettings/QualitySettings.asset` look for the lines with `RenderPipeline` and a non-null `guid:`, then resolve the guid through the asset's `.meta`. An asset assigned to the active quality level wins over the default one. Unity does not document the exact names of the YAML fields: search by word, not by field name, and mark `[?]` if doubt remains.
3. **Editor open + MCP**: `GraphicsSettings.currentRenderPipeline` (`null` = Built-in) is the certain answer → `references/mcp-extraction.md`.

No asset assigned → **Built-in Render Pipeline**. Note it in topic 1 as debt: Unity has deprecated it (from Unity 6.5).

Do not infer the pipeline from a file name: the asset is called whatever the project likes, and a `UniversalRenderPipelineAsset.asset` can sit in an imported sample without being in use.

### 1.3 Installed packages
- File: `Packages/manifest.json`
- Extract the relevant `dependencies`:

| Package | Architectural consequence |
|---|---|
| `com.unity.inputsystem` | Input System package **installed**. Which input is active is decided by the Player setting "Active Input Handling" (Old / New / Both), not by the package → phase 3.5 |
| `com.unity.addressables` | Modern asset loading |
| `com.unity.entities` | DOTS / ECS in use |
| `com.unity.netcode.gameobjects` | Unity-native networking (NGO) |
| `com.unity.services.multiplayer` | Unity Gaming Services for sessions/Relay |
| `com.unity.services.authentication` | UGS Auth (anonymous or linked) |
| `jp.hadashikick.vcontainer` | **VContainer DI** (OpenUPM scoped registry) — dominant DI-driven pattern |
| `Zenject` / `Extenject` (asset store) | Alternative DI framework |
| `com.unity.cinemachine` | Complex camera. Note the major: 3.x uses the `Unity.Cinemachine` namespace and `CinemachineCamera`, 2.x `Cinemachine` and `CinemachineVirtualCamera` |
| `com.unity.timeline` | Cutscenes / sequences |
| `com.unity.ai.navigation` | NavMesh |
| `com.unity.localization` | Localization system |
| Real XR plugin/SDK: `com.unity.xr.management` **or** `com.unity.xr.openxr` / `.meta-openxr` / `.interaction.toolkit` / `.hands` / `.oculus` (old Oculus plugin, deprecated from Unity 6.5: if present, note it as debt), **or** a vendor SDK (`com.meta.xr.*`, `Oculus/`, `OVR*`, Pico, Wave) | **VR/XR project** → topic 3.6 VR & Interaction (phase 3.7). One line only: do not distinguish the SDK here. ⚠️ `com.unity.modules.xr` **alone does NOT count** — it is the built-in module present in EVERY Unity project (false positive). You need an XR plugin/loader/SDK, not the module |
| Custom packages (scoped registry, git URL) | To be investigated |

### 1.3.bis Embedded local packages

Check `Packages/` for **embedded packages** (local folders, not upstream):
```
Glob: Packages/*/package.json
```
For every result that is NOT `manifest.json`:
- It is an embedded package (project code, editable, receives no updates)
- **Treat it as part of the project's codebase**, not as an external dependency
- Document it in topic 1 (`map/1-metadata.md`, "Embedded package" row) because it often holds critical utilities (e.g. SceneLoader wrapper, custom NetworkTransform)

Example: Boss Room has `Packages/com.unity.multiplayer.samples.coop/` embedded, with SceneLoaderWrapper, ClientNetworkTransform, SessionManager.

### 1.4 Build target & settings
- File: `ProjectSettings/ProjectSettings.asset`
- Extract: `productName`, `bundleVersion`, `companyName`, `defaultScreenWidth/Height`
- Look for platform-specific defines (e.g. UNITY_IOS, UNITY_ANDROID)

---

## Phase 2 — Scenes

Run at all levels (Quick includes 2.1-2.3, Standard/Deep include everything).

### 2.1 List of scenes
```
Glob: Assets/**/*.unity
```
Count and group by folder. E.g.:
- Assets/Scenes/Levels/ → 30 level scenes
- Assets/Scenes/UI/ → 5 UI scenes
- Assets/Scenes/Boot.unity → entry point?

### 2.2 Build settings (scenes active in the build)
- File: `ProjectSettings/EditorBuildSettings.asset`
- Extract the `m_Scenes` array — the scenes included in the build, in order
- **The first scene is usually the entry point**
- **Build Profiles (Unity 6)**: this file is the *global* scene list. A Build Profile can replace it with its own ("Override Global Scene List" option): then the effective list is the one of the active profile. If the project has Build Profile assets, note it in topic 2 and, with the editor open, ask the editor for the list (`EditorBuildSettings.scenes` = list of the active profile). The on-disk format of the profiles is not documented: not finding any with a grep does not prove there are none

### 2.3 Entry scene & boot flow
Identify the starting scene:
- First scene in EditorBuildSettings
- Or look for a `BootStrap`, `GameBoot`, `AppEntry` script

### 2.4 Scene loading flow (Standard+)
Grep the C# code:
```
SceneManager.LoadScene(
SceneManager.LoadSceneAsync(
Addressables.LoadSceneAsync(
NetworkManager.SceneManager.LoadScene(    # NGO
```

Map:
- Who loads what (file:line)
- Pattern: intermediate loading screen? Always async?
- Any central SceneLoader / SceneController

#### 2.4.bis Project-specific scene loader wrappers

**Important**: if the standard greps return **few hits** (e.g. <5 call sites in total in a project with many scenes) or they are concentrated in **a single file**, the project probably uses a **custom wrapper** for scene loading.

Typical wrapper patterns:
- `SceneLoaderWrapper.Instance.LoadScene(name, useNetworkSceneManager: bool)` (Boss Room style)
- `SceneController.LoadScene(...)`
- `MyGame.SceneManager.Transition(...)`
- `LevelLoader.Load(...)`

Strategy: if you suspect a wrapper, grep again with more generic patterns:
```
Grep: LoadScene\(
Grep: \.SceneManager\.
Grep: class.*Scene.*Wrapper
Grep: class.*Scene.*Loader
```

The wrapper often lives in:
- `Scripts/Utils/` or `Scripts/Infrastructure/`
- An **embedded local package** (see Phase 1.3.bis) — this is the Boss Room case
- A utility class acting as a proxy to SceneManager + NetworkManager.SceneManager

Document the wrapper in topic 2 (`map/2-scene-flow.md`, "Scene loading" row) as a **scene loading convention**, not as an implementation detail. It is the point everything goes through.

### 2.5 Scene composition (Deep, or on-demand if Scene mapping = on)

Goal: beyond counting GameObjects, map **hierarchy + key components + `[SerializeField]` wiring** of the scenes that matter (where time gets lost: VR UI, WorldSpace canvases, gaze wiring). Feeds topic 2.5 (`map/2.5-scene-composition.md`; over the limit → one file per scene `map/2.5.N-<scene>.md`).

#### Which scenes to map (automatic selection)

Do NOT ask the user "which scenes". Use the **scene list of the Build Settings** as the source:
- Source: scenes with `enabled: true` in `EditorBuildSettings` (MCP: `Unity_ManageScene GetBuildSettings`; fallback: parse `ProjectSettings/EditorBuildSettings.asset`; with Build Profiles the note in phase 2.2 applies).
- **Only the scenes active in the build** enter §2.5. Scenes outside the build (test, scratch, `(delete)`, `(obsolete)`) → ignored, unless the user explicitly asks.
- **Full**: deep-map all the build-enabled scenes.
- **Progressive**: deep-map only the scene the task touches; as long as build-enabled ones remain unmapped, 2.5 is 🟡 in INDEX and the missing ones are in `STATUS.archive.md` §Grow.
- If the user points out an extra critical scene outside the build, add it.

**Scope (CRITICAL for tokens)**: inside every selected scene, only the **critical objects** (managers, UI root, wiring hubs). NEVER dump all GameObjects. Cap the wiring table. Mark uncertain references `[?]`. Do NOT copy sensitive string values (`references/mcp-extraction.md`, section on secrets).

#### Branch A — MCP available (preferred)

If INDEX has `MCP: on` ("MCP" question of the setup) and the editor is open → **use the MCP tools**, do not parse YAML. Pre-check, details and tool names (they depend on the installed server) → `references/mcp-extraction.md`. In short, with the `unity-mcp` server:
- `Unity_ManageScene GetHierarchy(low Depth)` → tree, resolved names, no guids
- `Unity_ManageGameObject get_components(include_non_public_serialized: true)` on the critical objects only → resolved wiring
- Advantage: no `fileID→name→asset` chain, no parsing errors

#### Branch B — YAML fallback (editor closed / MCP off)

Open the `.unity`/`.prefab` file (it is YAML) and rebuild by hand:
- `m_Name` of the GameObjects → `fileID → name` map
- Components per object (`MonoBehaviour` blocks, `m_Script` → guid → resolve through `.meta`)
- `[SerializeField]` fields: the values `{fileID: ...}` / `{fileID, guid}` point to other objects/assets → resolve and note them
- Count the total GameObjects (`--- !u!1 &` lines) and identify the Managers in the scene

Branch B is more expensive and fragile: keep the scope even tighter and mark `[?]` every reference not resolved with certainty.

---

## Phase 3 — Architecture

The heart of the map. Determines how the project is organized.

### 3.1 Manager singletons (always run)
```
Grep: DontDestroyOnLoad(
```
For every result:
- Which class calls it?
- In which method (Awake? Start?)
- Lifecycle: does it instantiate itself or does it need a GameObject in the scene?

Fill in the list of Managers with a cross-scene lifetime.

### 3.2 Singleton pattern detection
```
Grep: public static.*Instance
Grep: private static.*instance
Grep: public static [A-Z][a-zA-Z]+ Instance
```
Distinguish:
- **Classic Singleton MonoBehaviour** (with DontDestroyOnLoad)
- **Static class** (no MonoBehaviour, pure logic)
- **ScriptableObject Singleton** (asset-based)

### 3.3 ScriptableObject types (Standard+)
```
Grep: : ScriptableObject
Grep: CreateAssetMenu
```
For every type found:
- Class name
- Menu name (from `CreateAssetMenu(menuName = "...")`)
- Count the assets of that type: filtered glob `Assets/**/*.asset`
- Identify "database" patterns (e.g. an `ItemDatabase` holding a list of `Item`)

### 3.4 Architecture pattern (Standard+)
Read `unity-patterns.md` → "Architecture Patterns" section. Determine:
- ECS? (presence of `IComponentData`, systems)
- MVC/MVP? (Models/Views/Controllers folders)
- Event-driven? (ScriptableObject events, C# events)
- Dependency Injection? (Zenject, VContainer)
- State Machine? (enum States + switch in Update, or GoF: `XxxState : BaseState` classes)
- Client/Server class split? (Netcode convention — see `unity-patterns.md`)

#### Stacked patterns: the norm in modern projects

**Do not look for a single "dominant pattern".** Modern Unity projects — especially netcode-centric or DI-driven ones — typically combine **3+ stacked patterns**:

```
Boss Room example:
┌────────────────────────────────────────┐
│ Layer 1: DI (VContainer)               │ ← composition root + scopes
│ Layer 2: State Machine GoF             │ ← ConnectionState + GameStateBehaviour
│ Layer 3: Client/Server class split     │ ← NGO-style convention
│ Layer 4: ScriptableObject Architecture │ ← GameEvent, IntVariable, Action SO
│ Layer 5: Pub/Sub MessageChannel        │ ← typed cross-system events
└────────────────────────────────────────┘
```

How to document it:
- **List all the patterns present**, ordered by how pervasive each one is in the codebase
- For each, state **at which layer of the project it operates** (global architecture, gameplay, UI, networking, etc.)
- Explain **how they interact**: e.g. "DI provides the dependencies, the FSM states inject them via `[Inject]`, the client receives messages via NetworkedMessageChannel"
- Only if the project uses **one single clean pattern** (rare, usually prototypes/tutorials), use the wording "dominant pattern"

Documentation anti-pattern: writing "the project uses MVC" when it uses MVC only for the UI and the rest is ECS + Singleton. It is misleading.

### 3.5 Critical systems (Standard+)

**Promoted from Deep to Standard**: these systems are essential to find your way even in shallow maps — especially in netcode-centric projects or with complex save systems.

Identify and map:
- **Save system**: where does it live? PlayerPrefs? JSON? Easy Save? Custom binary? (Always relevant)
- **Input flow**: legacy (`Input.GetKey`) or new (`InputAction`)? Grepping the calls says what the code really uses; what is enabled is decided by the Player setting "Active Input Handling" (Old / New / Both). On file the hint is the `activeInputHandler` field of `ProjectSettings/ProjectSettings.asset`, whose values are not documented: to be verified (Dec 2026), mark `[?]`
- **Audio system**: scattered AudioSources, central AudioManager, middleware (FMOD/Wwise)?
- **UI framework**: uGUI? UI Toolkit? both?
- **Networking**: none, Mirror, Photon, Netcode for GameObjects? (Always relevant if present — it is half the project)

### 3.6 DI Registrations (Standard+ if a DI framework is detected)

> **Phase 3.6 ≠ topic 3.6.** This phase writes into **topic 3** (`map/3-architecture.md`, DI block). Topic 3.6 is VR and comes from phase 3.7.

If the project uses VContainer / Zenject / other DI frameworks:
- Find the **composition root** (e.g. `ApplicationController : LifetimeScope` for VContainer, `MonoInstaller` for Zenject)
- Extract the list of registrations: what is Singleton, what is Transient, what is Component
- Identify any **sub-scopes** (e.g. `GameStateBehaviour : LifetimeScope` = one scope per scene)
- Document in topic 3 (`map/3-architecture.md`, DI block)

Example format:
```
| Type | Lifetime | Notes |
|---|---|---|
| MessageChannel<T> | Instance | Local pub/sub |
| ConnectionManager | RegisterComponent | Connection FSM |
| ProfileManager | Singleton | Multi-profile |
```

### 3.7 VR / Interaction (ONLY if XR was detected in Phase 1.3)

Run this phase **only** if Phase 1.3 detected a real XR plugin/SDK (`com.unity.xr.management`/openxr/meta-openxr/interaction.toolkit/hands, the old `oculus`, or a vendor SDK). `com.unity.modules.xr` alone is **not enough** (built-in in every project). Otherwise skip it (non-VR project → topic 3.6 = `n/a` in INDEX, no file). **Phase 3.7 → topic 3.6** (`map/3.6-vr-interaction.md`). Read the **XR / VR / Hand-tracking** section of `unity-patterns.md` to recognize the families without cataloguing them.

Generic detection (grep, not per SDK):
```
Grep: OVRCameraRig|XROrigin            # rig / tracking origin
Grep: OVRSkeleton|OVRHand|XRHand       # hand system / hand-tracking
Grep: XRGrabInteractable|XRRayInteractor|XRPokeInteractor   # XRI interaction tools
Grep: \.Contains\("Hand"|tag ==        # physical input → gameplay gating (physics-VR)
Grep: AddForce|AddImpulse              # hand velocity → impulse mechanic
```

Map, in §3.6, **only** what exists (SDK-agnostic fields): rig, hand system (+ where the colliders/capsules come from), interaction tools, **input→gameplay mechanic**, fragile couplings.

⚠️ **Limit of grep**: the real names of bones/capsules, and capsules generated at runtime by the skeleton, **are not in the code** → they are discovered only in Play. Mark those facts `🎮[RUNTIME]` in the topic file instead of guessing them. Do not conclude "the hand system does not exist" from an empty grep: it is often runtime-only.

---

## Phase 4 — Asset Systems

How Unity loads resources at runtime.

### 4.1 Resources folder (always)
```
Glob: Assets/Resources/
```
- Does it exist? Count the assets inside
- With >50 assets it is an anti-pattern (everything always included in the build)

### 4.2 Addressables (always)
```
Glob: Assets/AddressableAssetsData/
Glob: Assets/**/AddressableAssetGroups/
```
If they exist:
- Addressables system active
- Look for `Addressables.LoadAssetAsync` in the code for the usage pattern

### 4.3 Custom AssetBundles (Standard+)
```
Grep: AssetBundle.LoadFromFile
Grep: AssetBundleManifest
```
If present, custom or legacy system.

### 4.4 Streaming & remote (Deep)
```
Grep: UnityWebRequest
Grep: WWW.LoadFromCacheOrDownload
```
Assets downloaded at runtime → important flag for the architecture.

---

## Phase 5 — Conventions & Lessons (Standard+)

A mix of automatic detection + (if possible) user input.

### 5.1 Naming conventions (auto-detectable)
Observe patterns in the Glob/Grep output:
- Suffix for ScriptableObjects (e.g. `WeaponSO`, `Weapon_SO`, `WeaponConfig`, or none)?
- Prefix for prefabs (e.g. `pref_Enemy`, `Enemy_Prefab`)?
- Server/Client split convention (e.g. `ServerXxx`/`ClientXxx`)?
- Partial class pattern (`X.cs` + `X.Client.cs`)?
- Namespace convention (e.g. `MyCompany.Project.Area`)?
- Folder structure convention?

### 5.2 "What not to touch" — interactive mode
If the user is available, ask:
- "Are there fragile or legacy parts of the code that should not be touched?"
- "Are there generated files that must not be edited by hand?"
- "Critical assets (e.g. master config) that need care?"

### 5.2.bis "What not to touch" — without the user (non-interactive session)

Non-interactive session = **nobody to ask**: session started with `-p`, subagent, background job. It is not the "auto" permission mode: there the user is present, and the questions in 5.2 are asked.

If the user is NOT available, infer from evidence in the code and mark it **explicitly as speculative**:

| Signal detected | Inference for §8 "NOT touch" |
|---|---|
| FSM with many interconnected states | "Adding states means updating all the transitions" |
| DI Configure() with a specific order | "The order of the registrations is significant" |
| Partial classes (`.Client.cs`) | "Partial pattern — do not move into a separate class" |
| Singleton + static lookup | "Changes to the singleton API mean touching every caller" |
| Embedded local package | "Project code, not upstream — changes stay local" |
| NetworkObject registration list | "Adding/removing prefabs requires explicit registration" |

Prefix every entry with `**[Inferred]**:` for clarity (`**[Inferito]**:` in Italian maps).

### 5.3 Lessons learned

If the user is available, ask. Otherwise, in a non-interactive session, apply the "**traceable to the observation**" rule:

#### What goes into §7 Lessons (non-interactive session: allowed only if traceable)

An "inferred" lesson is allowed **only if** it can be traced to a concrete observation of the code. Mark it `**[Inferred]**:` and cite the evidence:

✅ Allowed: *"`[Inferred]` All gameplay scene transitions go through `SceneLoaderWrapper.Instance.LoadScene(...)` (found in 6 call sites). Bypassing the wrapper breaks netcode synchronization."*  
✅ Allowed: *"`[Inferred]` `useNetworkSceneManager: true` is the default for everything except the bootstrap (observed in 5/6 call sites). `false` only for `MainMenu` from `OfflineState`."*  
❌ NOT allowed: *"The code is well organized"* (a judgement, not an observation)  
❌ NOT allowed: *"It is probably better to use Addressables"* (a recommendation, not a lesson)

#### Difference between §7 Lessons and §8 NOT touch

The two topics look similar but have a different purpose:

| | §7 Lessons Learned | §8 Things to NOT touch |
|---|---|---|
| **Purpose** | "How to work successfully here" | "What you break if you change it without thinking" |
| **Example** | "Use SceneLoaderWrapper, not SceneManager directly" | "ApplicationController.Configure(): the order of the registrations is significant" |
| **Trigger without the user** | Recurring usage pattern observed | Complexity/fragility detected in the code |
| **Traceable?** | Yes (with `[Inferred]` + evidence) | Yes (mapped by the signals→inferences table in 5.2.bis) |

When in doubt: "how to do X correctly" → §7. "What NOT to change lightly" → §8.

#### Fallback if there is not enough evidence

If, without the user, no traceable recurring usage pattern emerges, write in topic 7:
> *"Section filled in by the team over time. Auto-generated: no traceable lessons learned in this pass."*

An explicitly empty section is better than speculation.

---

## Phase 6 — Generate the `pmap/` folder

Generate the `pmap/` folder in the chosen location ("Location" question of the setup), from the templates (detail → `../unity-project-mapper-setup/references/discovery-mode.md` Step 4):
- `INDEX.md` from `assets/index_template.md` — always-on. Frontmatter (Location, Depth, Mode, Scene, MCP, Auto-update, Date) + routing with ⬜/🟡/✅ **coverage** per topic + "START HERE". Coverage lives ONLY here.
- `map/N-topic.md` from `assets/topic_template.md` — **one file per explored topic**, never a single MAP. In Seed mode create only the files of the explored topics; the rest stay ⬜ in INDEX with no file. Topic over ~6000 chars → sub-topics `map/N.M-….md` (2.5 → one file per scene; 3 → one file per critical system).
- `STATUS.md` + `STATUS.archive.md` from `assets/project_status_template.md` — STATUS current task only; backlog/ideas/Grow areas (in Seed: the ⬜ topics) → archive.
- `CHANGELOG.md` from `assets/changelog_template.md` — first row "Map generated".

Conditional topics: 2.5 Scene composition (only if Scene mapping = on) and 3.6 VR (only if XR) → if not applicable `n/a` in INDEX, no file.

Which topics to fill in depending on depth:

| Depth / Mode | Phases included |
|---|---|
| **Seed** (Progressive) | Phase 0: 1 (+1.3.bis), 2.1, 2.3 → `map/1-metadata.md` + `map/2-scene-flow.md`. The rest = ⬜ in INDEX, no file |
| Quick | 1 (+ 1.3.bis), 2.1-2.3, 3.1, 4.1-4.2 |
| Standard | 1 (+ 1.3.bis), 2, 3 (includes 3.5; phase 3.6 if there is DI; phase 3.7 if XR → topic 3.6), 4, 5 (auto-detect) |
| Deep | All |
| Scene Composition (§2.5) | Included in Deep; or on-demand (Grow) when Scene mapping = on and a task touches a scene |

In **Progressive** mode, a ⬜ topic expands with the tasks (Grow) by running the relevant phase. In INDEX it becomes ✅ only once the phase is completed; as long as something is left it is 🟡 and the file closes with the `To explore:` line (marker criteria → `references/grow.md`).

Save in: `pmap/` under the chosen location (`<root>/pmap/` or `<root>/.claude/pmap/`).

---

## Cost

There are no numbers here: no measurements exist, and the cost depends on how big the project is. The order in which the phases are written holds: the first ones cost little and orient a lot (Phase 1 is a few settings files); scene composition (phase 2.5) is the most expensive point, which is why it is opt-in with a tight scope. The Seed spends only Phase 1 + 2.1 + 2.3 and leaves the rest to the tasks that touch it. What is spent once is paid back by the following sessions, which read the map instead of exploring again.

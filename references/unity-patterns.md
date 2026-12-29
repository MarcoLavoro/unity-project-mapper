# Unity Patterns Library

Common patterns in Unity projects, organised by area. Use this library during discovery to recognise quickly what you are looking at.

> **Long file: open only the section you need.** `Grep "^## "` on this file for the line numbers, then `Read` with `offset` up to the next heading. The headings are those of the contents below.

## Contents
1. [Render pipelines](#render-pipelines)
2. [Input systems](#input-systems)
3. [Asset loading](#asset-loading)
4. [Manager / Singleton patterns](#manager--singleton-patterns)
5. [XR / VR / Hand-tracking](#xr--vr--hand-tracking)
6. [Architecture patterns](#architecture-patterns)
7. [State management](#state-management)
8. [Common third-party frameworks](#common-third-party-frameworks)
9. [Antipattern detection](#antipattern-detection)

---

## Render Pipelines

> Which pipeline is **active** is told by the asset assigned in the Graphics/Quality settings (`GraphicsSettings.currentRenderPipeline`; `null` = Built-in), not by the presence of a file or a package: procedure in phase 1.2 of `references/discovery-protocol.md`. The "tells" below are clues.

### Built-in (legacy)
- **Tells**: no Render Pipeline Asset assigned in the Graphics/Quality settings
- **Typical shaders**: `Standard`, `Mobile/Diffuse`, `Particles/Standard`
- **Post-processing**: Post Processing Stack v2 (package `com.unity.postprocessing`)
- **Notes**: the historical pipeline, the one in most old tutorials. Unity has **deprecated** it (since Unity 6.5): if the project uses it, note it in topic 1 as debt and do not propose new work that relies on it without saying so.

### URP (Universal Render Pipeline)
- **Tells**: package `com.unity.render-pipelines.universal`; an asset of type Universal Render Pipeline Asset (the file name is free) with its `*Renderer*.asset`
- **Typical shaders**: `Universal Render Pipeline/Lit`, `URP/SimpleLit`, `URP/Unlit`
- **Post-processing**: Volume + Volume Profile (built-in)
- **Renderer Features**: in `ScriptableRendererFeature` assets
- **Notes**: used in mobile, indie, AA. High performance.

### HDRP (High Definition Render Pipeline)
- **Tells**: package `com.unity.render-pipelines.high-definition`; an asset of type HD Render Pipeline Asset (free file name)
- **Typical shaders**: `HDRP/Lit`, `HDRP/Unlit`, `HDRP/Hair`
- **Camera**: `HDAdditionalCameraData` component
- **Notes**: used in AAA, high fidelity. Hardware-heavy.

### Custom SRP
- **Tells**: classes extending `RenderPipeline` or `RenderPipelineAsset`
- **Notes**: rare. Search the code for `class XRenderPipeline : RenderPipeline`.

---

## Input Systems

### Legacy Input
- **API**: `Input.GetKey()`, `Input.GetAxis()`, `Input.GetButton()`
- **File**: `ProjectSettings/InputManager.asset`
- **Detection**: grep `Input.GetKey` / `Input.GetAxis` in the code

### New Input System
- **Package**: `com.unity.inputsystem`
- **API**: `InputAction`, `PlayerInput` component, `InputActionAsset`
- **File**: `*.inputactions` in Assets/
- **Detection**: grep `using UnityEngine.InputSystem`

### Hybrid (both active)
- **Where it shows**: Player setting "Active Input Handling" = **Both** (the other entries: Old, New). In the files the clue is the `activeInputHandler` field of `ProjectSettings/ProjectSettings.asset`; its numeric values are not documented (to be verified, Dec 2026): if it matters, ask or read the setting from the editor
- **When it happens**: migration under way or both needed (e.g. legacy + modern gamepad)
- **Implication**: two systems to maintain

### Rewired (third-party)
- **Asset**: `Rewired/` folder with proprietary assets
- **API**: `ReInput.players.GetPlayer(0).GetButton(...)`
- **Notes**: used in games that need robust multi-controller support

---

## Asset Loading

### Resources folder (legacy)
- **Folder**: `Assets/Resources/` (and subfolders, at any depth)
- **API**: `Resources.Load<T>("path")`
- **Limit**: everything always goes into the build, no streaming, no memory management
- **When it is OK**: <50 assets in total, prototypes
- **Anti-pattern signal**: >100 assets in Resources/

### Addressables (modern, recommended)
- **Package**: `com.unity.addressables`
- **Folder**: `Assets/AddressableAssetsData/`, `Assets/AddressableAssetGroups/`
- **API**: `Addressables.LoadAssetAsync<T>(key)`, `Addressables.InstantiateAsync`
- **Features**: streaming, remote bundles, memory management, async by default

### AssetBundles (custom legacy)
- **API**: `AssetBundle.LoadFromFile`, `AssetBundle.LoadFromMemory`
- **Setup**: manual build folder + manifest
- **Notes**: pre-Addressables. In a modern project it is often technical debt.

### Custom asset loader
- **Pattern**: custom `AssetLoader` or `IResourceProvider` class
- **Detection**: look for custom interfaces + factory methods

---

## Manager / Singleton Patterns

### Classic Singleton MonoBehaviour
```csharp
public class GameManager : MonoBehaviour {
    public static GameManager Instance { get; private set; }
    void Awake() {
        if (Instance != null && Instance != this) {
            Destroy(gameObject);
            return;
        }
        Instance = this;
        DontDestroyOnLoad(gameObject);
    }
}
```
- **Detection**: `DontDestroyOnLoad` + `public static.*Instance`
- **Lifecycle**: GameObject in the Boot scene, persists across scenes
- **When to worry**: >10 singletons suggest an over-centralised architecture

### Service Locator
```csharp
public static class Services {
    public static T Get<T>() where T : class { ... }
}
```
- **Detection**: static class with `Get<T>()` or `Register<T>()`
- **Alternative**: Dependency Injection

### ScriptableObject Service
```csharp
[CreateAssetMenu]
public class GameConfig : ScriptableObject { ... }
```
- **Detection**: ScriptableObject referenced by many scripts
- **Advantage**: editable in the editor, no runtime singleton

### Dependency Injection (Zenject / VContainer / Extenject)
- **Detection**: `using Zenject;` or `using VContainer;`
- **Pattern**: `[Inject]` on fields, `MonoInstaller` / `LifetimeScope`
- **Implication**: DI-driven architecture, more testable design

#### VContainer specifics
- **Package**: `jp.hadashikick.vcontainer` (OpenUPM scoped registry)
- **Composition root**: class extending `LifetimeScope`, registers the dependencies by overriding `Configure(IContainerBuilder builder)`
- **Lifetime API**:
  - `builder.RegisterComponent(component)` — existing instance (e.g. a NetworkManager already in the scene)
  - `builder.Register<T>(Lifetime.Singleton)` — POCO singleton
  - `builder.Register<T>(Lifetime.Scoped)` — child scope
  - `builder.Register<T>(Lifetime.Transient)` — new at every inject
  - `builder.RegisterEntryPoint<T>()` — auto-tick (Start/Tick/Dispose)
- **Sub-scope pattern**: classes extending `LifetimeScope` create a child scope (e.g. `GameStateBehaviour : LifetimeScope` = per-scene scope)
- **Injection**: `[Inject]` on a field/property/method, or constructor injection
- **How to detect it**: look for `jp.hadashikick.vcontainer` in `Packages/manifest.json`, or grep `: LifetimeScope` or `IContainerBuilder` in the code

#### Zenject / Extenject specifics
- **Asset**: `Plugins/Zenject/` or `Plugins/Extenject/` folder
- **Composition root**: `MonoInstaller` or `ScriptableObjectInstaller`
- **API**: `Container.Bind<T>().AsSingle()`, `.AsTransient()`, `.FromComponentOn(...)`
- **Context**: `SceneContext`, `ProjectContext` (cross-scene), `GameObjectContext` (per-object sub-scope)

---

## XR / VR / Hand-tracking

> Feeds topic **3.6 VR & Interaction** (`map/3.6-vr-interaction.md`). Do NOT catalogue every SDK: 4 families are enough to tell "what kind of VR it is", then map rig/hands/interaction generically. What counts is the **input→gameplay mechanics**, not the SDK.

### Is it an XR project? (detection)
- **Package**: a real XR plugin/SDK in `manifest.json` — `com.unity.xr.management` (loader), or `com.unity.xr.openxr` / `.meta-openxr` / `.interaction.toolkit` / `.hands` / `.oculus` (old plugin), or a vendor SDK (`com.meta.xr.sdk.*`, `Oculus/` folder, `OVR*` scripts, Pico, Wave).
- ⚠️ **`com.unity.modules.xr` does NOT count**: it is the built-in module present in every Unity project → on its own it is a false positive. You need a plugin/loader/SDK, not the module.
- If present → fill in topic 3.6. If absent → not a VR project: 3.6 = `n/a` in INDEX.

### The 4 families (recognise them, do not catalogue them)
| Family | Detection | Notes |
|---|---|---|
| **OpenXR base** | `com.unity.xr.openxr` + `XROrigin`; on Quest also `com.unity.xr.meta-openxr` | Unity's standard plugin loader; often underneath XRI. It is the current route for Meta Quest too |
| **XRI (XR Interaction Toolkit)** | `com.unity.xr.interaction.toolkit`, `XRGrabInteractable`, `XRRayInteractor` | Unity-native interaction abstraction (grab/ray/poke/direct) |
| **Meta SDK (OVR)** | `OVRCameraRig`, `OVRSkeleton`, `OVRHand`, `Oculus/` folder, `com.meta.xr.sdk.*` | Quest hand-tracking; skeleton + physics capsules generated at runtime. If the loader is still `com.unity.xr.oculus`: deprecated since Unity 6.5 (replacement: OpenXR + `com.unity.xr.meta-openxr`) → debt to note in topic 3.6 |
| **XR Hands** | `com.unity.xr.hands`, `XRHand`, `XRHandJoint` | Unity-native cross-vendor hand-tracking |

### Rig / camera
- Look for `OVRCameraRig` (Meta) or `XROrigin` (Unity). It is the tracking origin + HMD camera.
- Document: where it lives (prefab/scene), tracking origin (Floor/Device).

### Hand system (hand-tracking)
- **Meta**: `OVRSkeleton` exposes bones + **physics capsules generated at runtime** → the real names of the capsules/bones are found out **only in Play** = mark `🎮[RUNTIME]` in topic 3.6.
- **XR Hands**: `XRHandSubsystem` + `XRHandJoint` (enumerated joints, more reliable to grep).
- Key point to map: **where the colliders** that touch the gameplay **come from** (auto-generated by the skeleton vs manual colliders on a prefab).

### Interaction tools
- **grab**: `XRGrabInteractable` (XRI) or custom grab; **ray**: `XRRayInteractor`; **poke**: `XRPokeInteractor`; **direct**: direct capsule↔object collision (common in physics-VR without XRI).

### "Physical input → gameplay" mechanics (the heart of physics-VR)
Recurring pattern in physics-based VR games (e.g. table football, ping-pong, percussion):
- The game object has a **proxy rigidbody**; the hand does not "grab" it but **hits** it.
- **Gating by name**: `collider.name.Contains("Hand")` (or a tag) filters which colliders count as a "hand". ⚠️ fragile: it depends on the skeleton's runtime naming → report it in §3.6 "Fragile couplings" + often `🎮[RUNTIME]`.
- **Velocity → impulse**: the velocity of the hand capsule on contact → `Rigidbody.AddForce`/impulse on the object.
- Document these 3 steps: without them, every gameplay change means reading the physics code again from scratch.

---

## Architecture Patterns

### ECS / DOTS
- **Package**: `com.unity.entities`
- **Detection**: 
  - `: IComponentData` (component)
  - `: ISystem` or `SystemBase` (system)
  - `[BurstCompile]`
- **Folder**: often `Systems/`, `Components/`, `Aspects/`
- **Implication**: a paradigm totally different from MonoBehaviour. Performance-critical.

### MVC / MVP / MVVM
- **Folder structure**: `Models/`, `Views/`, `Controllers/` or `Presenters/` or `ViewModels/`
- **Detection**: class names with a suffix (`*Controller`, `*Presenter`, `*View`)
- **Notes**: often applied only to the UI, not to the whole project

### Event-driven (ScriptableObject events)
- **Pattern**:
  ```csharp
  [CreateAssetMenu]
  public class GameEvent : ScriptableObject {
      public event Action OnRaise;
      public void Raise() => OnRaise?.Invoke();
  }
  ```
- **Detection**: ScriptableObject with `event Action` or `UnityEvent`
- **Implication**: strong decoupling, asset-driven

### Event-driven (C# events / Action)
- **Pattern**: `public static event Action OnPlayerDeath;`
- **Detection**: `event Action` in static classes or Managers
- **Implication**: decoupling through code, no assets

### State Machine (custom)
- **Pattern**: enum + switch in Update
  ```csharp
  enum GameState { Menu, Playing, Paused }
  void Update() { switch(state) { ... } }
  ```
- **Framework**: Animator (with state behaviours), UnityStateMachine, custom FSM

### State Machine (Gang of Four pattern)
- **Pattern**: states as separate classes extending an abstract `BaseState`
  ```csharp
  abstract class ConnectionState { abstract void Enter(), Exit(), OnXxx(); }
  class OfflineState : ConnectionState { ... }
  class HostingState : ConnectionState { ... }
  ```
- **Detection**: abstract class + N concrete classes in a `States/` or `*State/` folder
- **Implication**: clean, but adding a state means updating all the transitions

### Client/Server Class Split (Netcode convention)

Dominant pattern in Unity Netcode for GameObjects / Mirror projects, where server-authoritative logic and client visualization are split into **distinct classes** instead of being handled with scattered `if (IsServer)` / `if (IsClient)`.

- **Detection**:
  - Pairs of classes `ServerXxx` + `ClientXxx` with the same suffix
  - Partial classes split: `Xxx.cs` + `Xxx.Client.cs`
  - Prefabs holding both scripts (server + client)
- **Typical examples**:
  - `ServerCharacter` (authoritative NetworkBehaviour) + `ClientCharacter` (visualization)
  - `ServerCharSelectState` + `ClientCharSelectState`
  - `MeleeAction.cs` (logic) + `MeleeAction.Client.cs` (visual FX)
- **Convention**: every script does an early return on `!IsServer` / `!IsClient`
- **When to document it**: >5 ServerX/ClientX pairs make it the dominant pattern — flag it in topic 3 (`map/3-architecture.md`) as the main convention
- **Implication for new features**: adding new gameplay means replicating the pattern (1 server file + 1 client file). No shortcuts with if-server in a single class.

---

## State Management

### PlayerPrefs (basic)
- **API**: `PlayerPrefs.SetInt`, `PlayerPrefs.GetString`
- **Storage**: Windows Registry / macOS plist / Android SharedPreferences
- **Limit**: primitive key-values only, no complex objects

### JSON serialization
- **API**: `JsonUtility.ToJson` (Unity-native) or `Newtonsoft.Json` (more powerful)
- **Detection**: `.json` files in `Application.persistentDataPath`

### Binary serialization (legacy)
- **API**: `BinaryFormatter`
- **Notes**: obsolete and advised against by Microsoft for security reasons (deserializing untrusted data executes code); often in old projects → report it in topic 7

### Easy Save (third-party)
- **Package**: asset store
- **API**: `ES3.Save("key", value)`
- **Notes**: handles automatic serialization for Unity types too

### Custom save system
- **Pattern**: `SaveManager` class + `ISaveable` interface
- **Detection**: look for `Save()` / `Load()` methods + a common interface

---

## Common Third-party Frameworks

| Framework | Detection | What it does |
|---|---|---|
| **DOTween** | `using DG.Tweening;` | Animation tweening |
| **LeanTween** | `LeanTween.move(` | Tweening (lightweight) |
| **UniTask** | `using Cysharp.Threading.Tasks;` | async/await for Unity |
| **Odin Inspector** | `using Sirenix.OdinInspector;` | Enhanced inspector |
| **Easy Save** | `using ES3;` | Save system |
| **FMOD** | `using FMODUnity;` | Audio middleware |
| **Wwise** | `using AK.Wwise;` | Audio middleware |
| **Mirror** | `using Mirror;` | Networking |
| **Photon** | `using Photon.Pun;` | Networking (cloud) |
| **Netcode for GO** | `using Unity.Netcode;` | Networking Unity-native |
| **Behavior Designer** | `Assets/Behavior Designer/` | Behavior trees |
| **NodeCanvas** | `using NodeCanvas;` | Behavior trees + FSM |
| **Animancer** | `using Animancer;` | Animation runtime control |
| **TextMeshPro** | `using TMPro;` | Advanced text (included in Unity) |
| **Cinemachine** | 3.x: `using Unity.Cinemachine;` + `CinemachineCamera` · 2.x: `using Cinemachine;` + `CinemachineVirtualCamera` / `CinemachineFreeLook` | Procedural camera (package `com.unity.cinemachine`). The two majors are not source-compatible: note which one |
| **Shader Graph** | `*.shadergraph` files | Visual shader editor |
| **VFX Graph** | `*.vfx` files | Visual VFX editor |

---

## Antipattern Detection

Patterns worth reporting in the map (topic 7 Lessons, `map/7-lessons.md`), without judgement, for awareness:

### FindObjectOfType abuse
- **Detection**: grep `FindObjectOfType|FindObjectsOfType|FindFirstObjectByType|FindAnyObjectByType|GameObject\.Find`
- **Problem**: expensive, fragile, not testable
- **API**: `FindObjectOfType` is obsolete, and in recent Unity 6 versions `FindFirstObjectByType` is deprecated too; the replacement is `FindAnyObjectByType`. Occurrences of the first two are upgrade debt as well
- **Threshold**: >20 occurrences = problematic pattern

### Static state leak
- **Detection**: modifiable `public static` fields (not properties)
- **Problem**: uncontrolled global state, hard to reset between game sessions

### God object
- **Detection**: MonoBehaviour class with >500 lines and many responsibilities
- **Problem**: hard to change without breaking something else

### Everything in Resources
- **Detection**: `Assets/Resources/` with >100 assets
- **Problem**: everything always in the build, no memory management

### Coroutine spaghetti
- **Detection**: nested `StartCoroutine` calls or long yield chains
- **Problem**: difficult error handling, complex debugging
- **Migration**: UniTask solves many cases

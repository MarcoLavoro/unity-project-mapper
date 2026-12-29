# Unity Patterns Library

Pattern comuni nei progetti Unity, organizzati per area. Usa questa libreria durante il discovery per riconoscere rapidamente cosa stai guardando.

> **File lungo: apri solo la sezione che ti serve.** `Grep "^## "` su questo file per i numeri di riga, poi `Read` con `offset` fino al titolo successivo. I titoli sono quelli dell'indice qui sotto.

## Indice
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

> Quale pipeline è **attiva** lo dice l'asset assegnato nei Graphics/Quality settings (`GraphicsSettings.currentRenderPipeline`; `null` = Built-in), non la presenza di un file o di un package: procedura nella fase 1.2 di `references/discovery-protocol.md`. I «rivelatori» qui sotto sono indizi.

### Built-in (legacy)
- **Rivelatori**: nessun Render Pipeline Asset assegnato nei Graphics/Quality settings
- **Shader tipici**: `Standard`, `Mobile/Diffuse`, `Particles/Standard`
- **Post-processing**: Post Processing Stack v2 (package `com.unity.postprocessing`)
- **Note**: la pipeline storica, quella di gran parte dei tutorial vecchi. Unity l'ha **deprecata** (da Unity 6.5): se il progetto la usa, annotalo nel topic 1 come debito e non proporre lavoro nuovo che la presupponga senza dirlo.

### URP (Universal Render Pipeline)
- **Rivelatori**: package `com.unity.render-pipelines.universal`; un asset di tipo Universal Render Pipeline Asset (il nome del file è libero) con i suoi `*Renderer*.asset`
- **Shader tipici**: `Universal Render Pipeline/Lit`, `URP/SimpleLit`, `URP/Unlit`
- **Post-processing**: Volume + Volume Profile (built-in)
- **Renderer Features**: in `ScriptableRendererFeature` asset
- **Note**: usata in mobile, indie, AA. Performante.

### HDRP (High Definition Render Pipeline)
- **Rivelatori**: package `com.unity.render-pipelines.high-definition`; un asset di tipo HD Render Pipeline Asset (nome del file libero)
- **Shader tipici**: `HDRP/Lit`, `HDRP/Unlit`, `HDRP/Hair`
- **Camera**: `HDAdditionalCameraData` component
- **Note**: usata in AAA, alta fedeltà. Hardware-heavy.

### Custom SRP
- **File rivelatori**: classi che estendono `RenderPipeline` o `RenderPipelineAsset`
- **Note**: raro. Cerca nel codice `class XRenderPipeline : RenderPipeline`.

---

## Input Systems

### Legacy Input
- **API**: `Input.GetKey()`, `Input.GetAxis()`, `Input.GetButton()`
- **File**: `ProjectSettings/InputManager.asset`
- **Detection**: grep `Input.GetKey` / `Input.GetAxis` nel codice

### New Input System
- **Package**: `com.unity.inputsystem`
- **API**: `InputAction`, `PlayerInput` component, `InputActionAsset`
- **File**: `*.inputactions` in Assets/
- **Detection**: grep `using UnityEngine.InputSystem`

### Hybrid (entrambi attivi)
- **Dove si vede**: Player setting «Active Input Handling» = **Both** (le altre voci: Old, New). A file l'indizio è il campo `activeInputHandler` di `ProjectSettings/ProjectSettings.asset`; i suoi valori numerici non sono documentati (da verificare, dic 2026): se conta, chiedi o leggi il setting dall'editor
- **Quando capita**: migrazione in corso o entrambi necessari (es. legacy + gamepad moderno)
- **Implicazione**: doppio sistema da mantenere

### Rewired (third-party)
- **Asset**: `Rewired/` folder con asset proprietari
- **API**: `ReInput.players.GetPlayer(0).GetButton(...)`
- **Note**: usato in giochi che richiedono multi-controller robusto

---

## Asset Loading

### Resources folder (legacy)
- **Folder**: `Assets/Resources/` (e sottocartelle, qualsiasi profondità)
- **API**: `Resources.Load<T>("path")`
- **Limite**: tutto buildato sempre, no streaming, no memory management
- **Quando è OK**: <50 asset totali, prototipi
- **Anti-pattern signal**: >100 asset in Resources/

### Addressables (modern, raccomandato)
- **Package**: `com.unity.addressables`
- **Folder**: `Assets/AddressableAssetsData/`, `Assets/AddressableAssetGroups/`
- **API**: `Addressables.LoadAssetAsync<T>(key)`, `Addressables.InstantiateAsync`
- **Features**: streaming, remote bundles, memory management, async by default

### AssetBundles (custom legacy)
- **API**: `AssetBundle.LoadFromFile`, `AssetBundle.LoadFromMemory`
- **Setup**: cartella build manuale + manifest
- **Note**: pre-Addressables. Se presente in progetto moderno, spesso debito tecnico.

### Custom asset loader
- **Pattern**: classe `AssetLoader` o `IResourceProvider` custom
- **Detection**: cerca interfacce custom + factory method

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
- **Lifecycle**: GameObject in scena di Boot, persiste cross-scene
- **Quando preoccuparsi**: >10 singleton suggerisce architettura over-centralizzata

### Service Locator
```csharp
public static class Services {
    public static T Get<T>() where T : class { ... }
}
```
- **Detection**: classe static con `Get<T>()` o `Register<T>()`
- **Alternative**: Dependency Injection

### ScriptableObject Service
```csharp
[CreateAssetMenu]
public class GameConfig : ScriptableObject { ... }
```
- **Detection**: ScriptableObject referenziato da molti script
- **Vantaggio**: editable in editor, no singleton runtime

### Dependency Injection (Zenject / VContainer / Extenject)
- **Detection**: `using Zenject;` o `using VContainer;`
- **Pattern**: `[Inject]` su campi, `MonoInstaller` / `LifetimeScope`
- **Implicazione**: architettura DI-driven, design più testabile

#### VContainer specifics
- **Package**: `jp.hadashikick.vcontainer` (OpenUPM scoped registry)
- **Composition root**: classe che estende `LifetimeScope`, registra dependencies in override di `Configure(IContainerBuilder builder)`
- **Lifetime API**:
  - `builder.RegisterComponent(component)` — istanza esistente (es. NetworkManager già in scena)
  - `builder.Register<T>(Lifetime.Singleton)` — POCO singleton
  - `builder.Register<T>(Lifetime.Scoped)` — scope figlio
  - `builder.Register<T>(Lifetime.Transient)` — nuovo ogni inject
  - `builder.RegisterEntryPoint<T>()` — auto-tick (Start/Tick/Dispose)
- **Sub-scope pattern**: classi che estendono `LifetimeScope` creano scope figlio (es. `GameStateBehaviour : LifetimeScope` = scope per scena)
- **Injection**: `[Inject]` su field/property/method, o constructor injection
- **Quando rilevarla**: cerca `Packages/manifest.json` per `jp.hadashikick.vcontainer`, oppure grep `: LifetimeScope` o `IContainerBuilder` nel codice

#### Zenject / Extenject specifics
- **Asset**: cartella `Plugins/Zenject/` o `Plugins/Extenject/`
- **Composition root**: `MonoInstaller` o `ScriptableObjectInstaller`
- **API**: `Container.Bind<T>().AsSingle()`, `.AsTransient()`, `.FromComponentOn(...)`
- **Context**: `SceneContext`, `ProjectContext` (cross-scene), `GameObjectContext` (sub-scope per oggetto)

---

## XR / VR / Hand-tracking

> Alimenta il topic **3.6 VR & Interaction** (`map/3.6-vr-interaction.md`). NON catalogare ogni SDK: bastano 4 famiglie per capire "che VR è", poi mappa rig/mani/interaction in modo generico. La parte che conta è la **meccanica input→gameplay**, non l'SDK.

### È un progetto XR? (detection)
- **Package**: un plugin/SDK XR reale in `manifest.json` — `com.unity.xr.management` (loader), o `com.unity.xr.openxr` / `.meta-openxr` / `.interaction.toolkit` / `.hands` / `.oculus` (vecchio plugin), o SDK vendor (`com.meta.xr.sdk.*`, cartella `Oculus/`, script `OVR*`, Pico, Wave).
- ⚠️ **`com.unity.modules.xr` NON conta**: è il modulo built-in presente in ogni progetto Unity → da solo è un falso positivo. Serve un plugin/loader/SDK, non il modulo.
- Se presente → compila il topic 3.6. Se assente → progetto non-VR: 3.6 = `n/a` in INDEX.

### Le 4 famiglie (riconoscile, non catalogarle)
| Famiglia | Detection | Note |
|---|---|---|
| **OpenXR base** | `com.unity.xr.openxr` + `XROrigin`; su Quest anche `com.unity.xr.meta-openxr` | Plugin loader standard Unity; spesso sotto XRI. È la strada attuale anche per Meta Quest |
| **XRI (XR Interaction Toolkit)** | `com.unity.xr.interaction.toolkit`, `XRGrabInteractable`, `XRRayInteractor` | Astrazione interazione Unity-native (grab/ray/poke/direct) |
| **Meta SDK (OVR)** | `OVRCameraRig`, `OVRSkeleton`, `OVRHand`, cartella `Oculus/`, `com.meta.xr.sdk.*` | Hand-tracking Quest; skeleton + capsule fisiche generate a runtime. Se il loader è ancora `com.unity.xr.oculus`: deprecato da Unity 6.5 (sostituto: OpenXR + `com.unity.xr.meta-openxr`) → debito da annotare nel topic 3.6 |
| **XR Hands** | `com.unity.xr.hands`, `XRHand`, `XRHandJoint` | Hand-tracking cross-vendor Unity-native |

### Rig / camera
- Cerca `OVRCameraRig` (Meta) o `XROrigin` (Unity). È il punto di tracking origin + camera HMD.
- Documenta: dove vive (prefab/scena), tracking origin (Floor/Device).

### Sistema mani (hand-tracking)
- **Meta**: `OVRSkeleton` espone bone + **capsule fisiche generate a runtime** → i nomi reali delle capsule/ossa si scoprono **solo in Play** = marca `🎮[RUNTIME]` nel topic 3.6.
- **XR Hands**: `XRHandSubsystem` + `XRHandJoint` (joint enumerati, più stabili da grep).
- Punto chiave da mappare: **da dove vengono i collider** che toccano il gameplay (skeleton auto-gen vs collider manuali su prefab).

### Interaction tools
- **grab**: `XRGrabInteractable` (XRI) o grab custom; **ray**: `XRRayInteractor`; **poke**: `XRPokeInteractor`; **direct**: collisione diretta capsula↔oggetto (comune in physics-VR senza XRI).

### Meccanica "input fisico → gameplay" (il cuore dei physics-VR)
Pattern ricorrente nei giochi VR physics-based (es. calcio da tavolo, ping-pong, percussioni):
- L'oggetto di gioco ha un **rigidbody proxy**; la mano non lo "afferra" ma lo **colpisce**.
- **Gating per nome**: `collider.name.Contains("Hand")` (o tag) filtra quali collider contano come "mano". ⚠️ fragile: dipende dal naming runtime dello skeleton → segnalalo in §3.6 "accoppiamenti fragili" + spesso `🎮[RUNTIME]`.
- **Velocità → impulso**: la velocità della capsula mano al contatto → `Rigidbody.AddForce`/impulso sull'oggetto.
- Documenta questi 3 passaggi: senza, ogni modifica al gameplay richiede di rileggere il codice fisica da zero.

---

## Architecture Patterns

### ECS / DOTS
- **Package**: `com.unity.entities`
- **Detection**: 
  - `: IComponentData` (componente)
  - `: ISystem` o `SystemBase` (sistema)
  - `[BurstCompile]`
- **Folder**: spesso `Systems/`, `Components/`, `Aspects/`
- **Implicazione**: paradigma totalmente diverso da MonoBehaviour. Performance-critical.

### MVC / MVP / MVVM
- **Folder structure**: `Models/`, `Views/`, `Controllers/` o `Presenters/` o `ViewModels/`
- **Detection**: nomi classi con suffix (`*Controller`, `*Presenter`, `*View`)
- **Note**: spesso applicato solo alla UI, non a tutto il progetto

### Event-driven (ScriptableObject events)
- **Pattern**:
  ```csharp
  [CreateAssetMenu]
  public class GameEvent : ScriptableObject {
      public event Action OnRaise;
      public void Raise() => OnRaise?.Invoke();
  }
  ```
- **Detection**: ScriptableObject con `event Action` o `UnityEvent`
- **Implicazione**: forte decoupling, asset-driven

### Event-driven (C# events / Action)
- **Pattern**: `public static event Action OnPlayerDeath;`
- **Detection**: `event Action` in classi static o Managers
- **Implicazione**: decoupling via codice, no asset

### State Machine (custom)
- **Pattern**: enum + switch in Update
  ```csharp
  enum GameState { Menu, Playing, Paused }
  void Update() { switch(state) { ... } }
  ```
- **Framework**: Animator (con state behaviour), UnityStateMachine, FSM custom

### State Machine (Gang of Four pattern)
- **Pattern**: stati come classi separate che estendono `BaseState` abstract
  ```csharp
  abstract class ConnectionState { abstract void Enter(), Exit(), OnXxx(); }
  class OfflineState : ConnectionState { ... }
  class HostingState : ConnectionState { ... }
  ```
- **Detection**: classe astratta + N classi concrete in cartella `States/` o `*State/`
- **Implicazione**: pulizia, ma serve aggiornare tutte le transizioni quando si aggiunge uno stato

### Client/Server Class Split (Netcode convention)

Pattern dominante nei progetti Unity Netcode for GameObjects / Mirror dove la logica server-authoritative e quella client-visualization vengono separate in **classi distinte** invece che gestite con `if (IsServer)` / `if (IsClient)` sparsi.

- **Detection**:
  - Coppie di classi `ServerXxx` + `ClientXxx` con stesso suffisso
  - Partial classes split: `Xxx.cs` + `Xxx.Client.cs`
  - Prefab che hanno entrambi gli script (server + client)
- **Esempi tipici**:
  - `ServerCharacter` (NetworkBehaviour autoritativo) + `ClientCharacter` (visualizzazione)
  - `ServerCharSelectState` + `ClientCharSelectState`
  - `MeleeAction.cs` (logica) + `MeleeAction.Client.cs` (FX visivi)
- **Convenzione**: ogni script fa early-return su `!IsServer` / `!IsClient`
- **Quando documentarla**: se rilevi >5 coppie ServerX/ClientX, è il pattern dominante — flaggalo nel topic 3 (`map/3-architecture.md`) come convenzione principale
- **Implicazione per nuovi feature**: aggiungere gameplay nuovo richiede replicare il pattern (1 file server + 1 file client). Non shortcuttare con if-server in classe singola.

---

## State Management

### PlayerPrefs (basic)
- **API**: `PlayerPrefs.SetInt`, `PlayerPrefs.GetString`
- **Storage**: Windows Registry / macOS plist / Android SharedPreferences
- **Limite**: solo key-value primitivi, no oggetti complessi

### JSON serialization
- **API**: `JsonUtility.ToJson` (Unity-native) o `Newtonsoft.Json` (più potente)
- **Detection**: file `.json` in `Application.persistentDataPath`

### Binary serialization (legacy)
- **API**: `BinaryFormatter`
- **Note**: obsoleto e sconsigliato da Microsoft per motivi di sicurezza (deserializzare dati non fidati esegue codice); spesso in progetti vecchi → segnalalo nel topic 7

### Easy Save (third-party)
- **Package**: asset store
- **API**: `ES3.Save("key", value)`
- **Note**: gestisce serializzazione automatica anche per tipi Unity

### Save System custom
- **Pattern**: classe `SaveManager` + `ISaveable` interface
- **Detection**: cerca metodi `Save()` / `Load()` + interfaccia comune

---

## Common Third-party Frameworks

| Framework | Detection | Cosa fa |
|---|---|---|
| **DOTween** | `using DG.Tweening;` | Animation tweening |
| **LeanTween** | `LeanTween.move(` | Tweening (lightweight) |
| **UniTask** | `using Cysharp.Threading.Tasks;` | async/await per Unity |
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
| **TextMeshPro** | `using TMPro;` | Testo avanzato (incluso in Unity) |
| **Cinemachine** | 3.x: `using Unity.Cinemachine;` + `CinemachineCamera` · 2.x: `using Cinemachine;` + `CinemachineVirtualCamera` / `CinemachineFreeLook` | Camera procedurale (package `com.unity.cinemachine`). Le due major non sono compatibili a livello di sorgente: annota quale |
| **Shader Graph** | `*.shadergraph` files | Shader visual editor |
| **VFX Graph** | `*.vfx` files | VFX visual editor |

---

## Antipattern Detection

Pattern che valgono la pena segnalare nella mappa (topic 7 Lessons, `map/7-lessons.md`) senza giudizio, ma per consapevolezza:

### FindObjectOfType abuse
- **Detection**: grep `FindObjectOfType|FindObjectsOfType|FindFirstObjectByType|FindAnyObjectByType|GameObject\.Find`
- **Problema**: costoso, fragile, non testabile
- **API**: `FindObjectOfType` è obsoleto, e nelle versioni recenti di Unity 6 è deprecato anche `FindFirstObjectByType`; il sostituto è `FindAnyObjectByType`. Le occorrenze delle prime due sono anche debito di upgrade
- **Soglia**: >20 occorrenze = pattern problematico

### Static state leak
- **Detection**: `public static` campi (non property) modificabili
- **Problema**: stato globale non controllato, difficile da resettare tra sessioni di gioco

### God object
- **Detection**: classe MonoBehaviour con >500 righe e molte responsabilità
- **Problema**: difficile da modificare senza rompere altro

### Resources tutto-dentro
- **Detection**: `Assets/Resources/` con >100 asset
- **Problema**: tutto nel build sempre, no memory management

### Coroutine spaghetti
- **Detection**: `StartCoroutine` annidate o catene lunghe di yield
- **Problema**: error handling difficile, debugging complesso
- **Migration**: UniTask risolve molti casi

# Discovery Protocol

Protocollo passo-passo per mappare un progetto Unity da zero. Le fasi sono in ordine di importanza: se hai poco budget di token, fermati prima.

> **File lungo: non leggerlo intero.** Trova la fase con `Grep` sul titolo (`^## Phase 2`, `^### 3.5`) e fai `Read` con `offset` da quella riga fino al titolo successivo. Quali fasi esegue la tua depth → tabella in Phase 6.

**Dove si scrive**: `§N` = topic N = file `map/N-….md` (un file per topic, mai un `MAP.md` unico). «Phase N» e i titoli `### N.M` sono invece le **fasi** di questo file. Ogni scrittura segue le Regole di SKILL.md: stile `File.cs:riga` + una riga, soglie in caratteri (topic ~6000 c → sotto-topic). La copertura ✅/🟡/⬜ vive solo nel routing di `INDEX.md`, non nei file `map/`.

## Indice: fase → topic

Fasi e topic hanno numeri simili ma non uguali. Il punto dove si sbaglia: la **fase 3.6 è la DI** e scrive nel topic 3; il **topic 3.6 è il VR** e nasce dalla fase 3.7. I numeri delle fasi non si cambiano, perché le righe `Da esplorare:` delle mappe già generate li citano: per non confonderli, scrivi sempre «fase» o «topic» davanti al numero.

| Titolo (per `Grep`) | Quando | Scrive nel topic |
|---|---|---|
| `## Pre-flight check` | sempre | — |
| `## Phase 0` Seed | Mode Progressive | 1 ✅ · 2 🟡 |
| `## Phase 1` (1.1–1.4, 1.3.bis) | sempre | 1 Metadata |
| `### 2.1` – `### 2.4` | 2.1–2.3 sempre · 2.4 Standard+ | 2 Scene flow |
| `### 2.5` | Deep, o Scene mapping on | 2.5 Scene composition |
| `### 3.1` `### 3.2` `### 3.4` `### 3.5` | 3.1 sempre · resto Standard+ | 3 Architecture |
| `### 3.3` | Standard+ | 4 ScriptableObject |
| `### 3.6` DI | Standard+, se c'è un framework DI | 3 Architecture (blocco DI) |
| `### 3.7` VR | se la fase 1.3 rileva XR | **3.6** VR & interaction |
| `## Phase 4` (4.1–4.4) | 4.1–4.2 sempre · 4.3 Standard+ · 4.4 Deep | 5 Asset loading |
| `### 5.1` | Standard+ | 6 Conventions |
| `### 5.2` · `### 5.3` | Standard+ | 8 NOT touch · 7 Lessons |
| `## Phase 6` | sempre | crea `pmap/` · tabella depth → fasi |

## Pre-flight check

Prima di iniziare:

```
Esiste cartella Assets/?            → è un progetto Unity
Esiste cartella ProjectSettings/?   → confermato
Esiste Packages/manifest.json?      → leggi i package usati
Esiste già pmap/INDEX.md nel root o in .claude? → STOP: la mappa c'è già
```

Se uno dei primi 3 manca, non è un progetto Unity valido. Conferma con l'utente prima di procedere.

Se la mappa c'è già, il discovery non si rifà: si lavora con la skill `unity-project-mapper` (lettura, Grow). Per rifarla da capo o spostarla → `../unity-project-mapper-setup/references/reconfigure-protocol.md`.

---

## Phase 0 — Seed (solo modo Progressive)

Se l'utente ha scelto **Mode: Progressive** (domanda «Mappa Full o Progressive» del setup), NON eseguire tutto il discovery. Genera uno **scheletro minimo** e lascia che cresca coi task.

**Seed = il minimo per orientarsi:**
- Phase 1 completa (metadata — bassissimo costo, alto valore)
- Phase 2.1 (lista scene) + 2.3 (entry scene / boot)
- Tutti gli altri topic → **⬜ in INDEX, nessun file**: il file `map/` nasce al primo Grow. Mai un file-segnaposto: un topic con due righe marcato 🟡 sembra esplorato e non verrà più ripreso
- Marcatori dopo il Seed: topic 1 ✅ · topic 2 🟡, e il file chiude con `Da esplorare: 2.2 build settings · 2.4 loading flow`

Poi STOP. Non esplorare §3 Architecture, §4 SO, §5 Asset, §2.5 Scene Composition finché un task non le tocca.

### Modo Grow — crescita incrementale

Quando un task successivo tocca un topic ⬜/🟡 si esplora **solo quel topic**: passi, tabella topic → fase e criterio dei marcatori in `grow.md`. Topic ⬜ = "non ancora guardato", NON "non esiste": non concludere "il progetto non ha networking" da una §3 ⬜. Topic ✅ → si legge, non si ri-esplora.

Se l'utente ha scelto **Full**, salta Phase 0 e procedi col discovery completo (Phase 1→6 secondo depth).

---

## Phase 1 — Project Metadata

Sempre eseguita, anche in Quick mode. Bassissimo costo, alto valore informativo.

### 1.1 Unity version
- File: `ProjectSettings/ProjectVersion.txt`
- Estrai: `m_EditorVersion` (es. `6000.3.5f1` = Unity 6.3; `2022.3.x` = Unity 2022 LTS)
- Nota se è LTS: in Unity 6 lo sono la 6.0 (`6000.0`) e la 6.3 (`6000.3`). Per le altre non dedurlo dal numero: se non lo sai, scrivi `LTS: da verificare`

### 1.2 Render pipeline
Tre segnali, dal più economico al più affidabile:

1. **Package** in `Packages/manifest.json`: `com.unity.render-pipelines.universal` → URP installato · `com.unity.render-pipelines.high-definition` → HDRP installato. Installato non vuol dire attivo.
2. **Asset assegnato**: in `ProjectSettings/GraphicsSettings.asset` e `ProjectSettings/QualitySettings.asset` cerca le righe con `RenderPipeline` e un `guid:` non nullo, poi risolvi il guid col `.meta` dell'asset. Un asset assegnato al livello di qualità attivo vince su quello di default. I nomi esatti dei campi YAML non sono documentati da Unity: cerca per parola, non per nome di campo, e marca `[?]` se resta il dubbio.
3. **Editor aperto + MCP**: `GraphicsSettings.currentRenderPipeline` (`null` = Built-in) è la risposta certa → `references/mcp-extraction.md`.

Nessun asset assegnato → **Built-in Render Pipeline**. Annotalo nel topic 1 come debito: Unity l'ha deprecata (da Unity 6.5).

Non dedurre la pipeline dal nome di un file: l'asset si chiama come vuole il progetto, e un `UniversalRenderPipelineAsset.asset` può stare in un sample importato senza essere in uso.

### 1.3 Packages installati
- File: `Packages/manifest.json`
- Estrai `dependencies` rilevanti:

| Package | Conseguenza architetturale |
|---|---|
| `com.unity.inputsystem` | Package Input System **installato**. Quale input è attivo lo decide il Player setting «Active Input Handling» (Old / New / Both), non il package → fase 3.5 |
| `com.unity.addressables` | Asset loading moderno |
| `com.unity.entities` | DOTS / ECS in uso |
| `com.unity.netcode.gameobjects` | Networking Unity-native (NGO) |
| `com.unity.services.multiplayer` | Unity Gaming Services per sessioni/Relay |
| `com.unity.services.authentication` | UGS Auth (anonima o linked) |
| `jp.hadashikick.vcontainer` | **VContainer DI** (OpenUPM scoped registry) — pattern dominante DI-driven |
| `Zenject` / `Extenject` (asset store) | DI framework alternativo |
| `com.unity.cinemachine` | Camera complessa. Annota la major: 3.x usa il namespace `Unity.Cinemachine` e `CinemachineCamera`, 2.x `Cinemachine` e `CinemachineVirtualCamera` |
| `com.unity.timeline` | Cutscene / sequenze |
| `com.unity.ai.navigation` | NavMesh |
| `com.unity.localization` | Sistema localizzazione |
| Plugin/SDK XR reale: `com.unity.xr.management` **o** `com.unity.xr.openxr` / `.meta-openxr` / `.interaction.toolkit` / `.hands` / `.oculus` (vecchio plugin Oculus, deprecato da Unity 6.5: se c'è, annotalo come debito), **o** SDK vendor (`com.meta.xr.*`, `Oculus/`, `OVR*`, Pico, Wave) | **Progetto VR/XR** → topic 3.6 VR & Interaction (fase 3.7). Una riga sola: non distinguere qui l'SDK. ⚠️ `com.unity.modules.xr` **da solo NON conta** — è il modulo built-in presente in OGNI progetto Unity (falso positivo). Serve un plugin/loader/SDK XR, non il modulo |
| Custom packages (scoped registry, git URL) | Da investigare |

### 1.3.bis Embedded local packages

Verifica `Packages/` per **embedded packages** (cartelle locali, non upstream):
```
Glob: Packages/*/package.json
```
Per ogni risultato che NON è `manifest.json`:
- È un embedded package (codice del progetto, modificabile, non riceve update)
- **Trattare come parte del codebase del progetto**, non come dipendenza esterna
- Documentare nel topic 1 (`map/1-metadata.md`, riga "Embedded package") perché spesso contiene utility critiche (es. wrapper SceneLoader, NetworkTransform custom)

Esempio: Boss Room ha `Packages/com.unity.multiplayer.samples.coop/` embedded con SceneLoaderWrapper, ClientNetworkTransform, SessionManager.

### 1.4 Build target & settings
- File: `ProjectSettings/ProjectSettings.asset`
- Estrai: `productName`, `bundleVersion`, `companyName`, `defaultScreenWidth/Height`
- Cerca platform-specific defines (es. UNITY_IOS, UNITY_ANDROID)

---

## Phase 2 — Scenes

Eseguita in tutti i livelli (Quick include 2.1-2.3, Standard/Deep includono tutto).

### 2.1 Lista scene
```
Glob: Assets/**/*.unity
```
Conta e raggruppa per cartella. Es:
- Assets/Scenes/Levels/ → 30 scene livello
- Assets/Scenes/UI/ → 5 scene UI
- Assets/Scenes/Boot.unity → entry point?

### 2.2 Build settings (scene attive nel build)
- File: `ProjectSettings/EditorBuildSettings.asset`
- Estrai array `m_Scenes` — sono le scene incluse nel build, in ordine
- **La prima scena è solitamente l'entry point**
- **Build Profiles (Unity 6)**: questo file è la scene list *globale*. Un Build Profile può sostituirla con la propria (opzione «Override Global Scene List»): allora la lista effettiva è quella del profilo attivo. Se il progetto ha asset Build Profile, annotalo nel topic 2 e, a editor aperto, chiedi la lista all'editor (`EditorBuildSettings.scenes` = lista del profilo attivo). Il formato su disco dei profili non è documentato: non trovarne con un grep non prova che non ci siano

### 2.3 Entry scene & boot flow
Identifica la scena di partenza:
- Prima scena in EditorBuildSettings
- O cerca uno script `BootStrap`, `GameBoot`, `AppEntry`

### 2.4 Scene loading flow (Standard+)
Grep nel codice C#:
```
SceneManager.LoadScene(
SceneManager.LoadSceneAsync(
Addressables.LoadSceneAsync(
NetworkManager.SceneManager.LoadScene(    # NGO
```

Mappa:
- Chi carica cosa (file:line)
- Pattern: loading screen intermedio? Async sempre?
- Eventuali SceneLoader / SceneController centrali

#### 2.4.bis Project-specific scene loader wrappers

**Importante**: se i grep standard ritornano **pochi hit** (es. <5 call site totali in un progetto con molte scene) o sono concentrati in **un unico file**, è probabile che il progetto usi un **wrapper custom** di scene loading.

Pattern tipici di wrapper:
- `SceneLoaderWrapper.Instance.LoadScene(name, useNetworkSceneManager: bool)` (Boss Room style)
- `SceneController.LoadScene(...)`
- `MyGame.SceneManager.Transition(...)`
- `LevelLoader.Load(...)`

Strategia: se sospetti un wrapper, fai grep ricerca aggiuntiva con pattern più generici:
```
Grep: LoadScene\(
Grep: \.SceneManager\.
Grep: class.*Scene.*Wrapper
Grep: class.*Scene.*Loader
```

Spesso il wrapper vive in:
- `Scripts/Utils/` o `Scripts/Infrastructure/`
- Un **embedded local package** (vedi Phase 1.3.bis) — questo è il caso di Boss Room
- Una utility class che fa proxy verso SceneManager + NetworkManager.SceneManager

Documenta il wrapper nel topic 2 (`map/2-scene-flow.md`, riga "Scene loading") come **convenzione di scene loading**, non come dettaglio implementativo. È il punto da cui tutto passa.

### 2.5 Scene composition (Deep, o on-demand se Scene mapping = on)

Obiettivo: oltre a contare i GameObject, mappare **gerarchia + componenti chiave + cablaggi `[SerializeField]`** delle scene che contano (dove si perde tempo: UI VR, canvas WorldSpace, gaze wiring). Alimenta il topic 2.5 (`map/2.5-scene-composition.md`; oltre soglia → un file per scena `map/2.5.N-<scena>.md`).

#### Quali scene mappare (selezione automatica)

NON chiedere all'utente "quali scene". Usa la **scene list del Build Settings** come fonte:
- Fonte: scene con `enabled: true` in `EditorBuildSettings` (MCP: `Unity_ManageScene GetBuildSettings`; fallback: parse `ProjectSettings/EditorBuildSettings.asset`; con i Build Profile vale la nota della fase 2.2).
- **Solo le scene attive nel build** entrano in §2.5. Le scene fuori build (test, scratch, `(delete)`, `(obsolete)`) → ignorate, salvo richiesta esplicita dell'utente.
- **Full**: deep-map tutte le scene build-enabled.
- **Progressive**: deep-map solo la scena che il task tocca; finché ne restano di build-enabled non mappate il 2.5 è 🟡 in INDEX e le mancanti stanno in `STATUS.archive.md` §Grow.
- Se l'utente segnala manualmente una scena extra critica fuori build, aggiungila.

**Scope (CRITICO per il token)**: dentro ogni scena selezionata, solo gli **oggetti critici** (manager, UI root, wiring hub). MAI dump di tutti i GameObject. Cap la tabella cablaggi. Marca `[?]` le reference incerte. NON copiare valori-stringa sensibili (`references/mcp-extraction.md`, sezione sui secret).

#### Ramo A — MCP disponibile (preferito)

Se in INDEX c'è `MCP: on` (domanda «MCP» del setup) e l'editor è aperto → **usa i tool MCP**, non parsare YAML. Pre-check, dettagli e nomi dei tool (dipendono dal server installato) → `references/mcp-extraction.md`. In sintesi, col server `unity-mcp`:
- `Unity_ManageScene GetHierarchy(Depth basso)` → albero, nomi risolti, no guid
- `Unity_ManageGameObject get_components(include_non_public_serialized: true)` sui soli oggetti critici → cablaggi risolti
- Vantaggio: niente catena `fileID→nome→asset`, niente errori di parsing

#### Ramo B — Fallback YAML (editor chiuso / MCP off)

Apri il file `.unity`/`.prefab` (è YAML) e ricostruisci a mano:
- `m_Name` dei GameObject → mappa `fileID → nome`
- Componenti per oggetto (blocchi `MonoBehaviour`, `m_Script` → guid → risolvi via `.meta`)
- Campi `[SerializeField]`: i valori `{fileID: ...}` / `{fileID, guid}` puntano ad altri oggetti/asset → risolvi e annota
- Conta GameObject totali (righe `--- !u!1 &`) e identifica i Manager in scena

Il ramo B è più costoso e fragile: tieni lo scope ancora più stretto e marca `[?]` ogni reference non risolta con certezza.

---

## Phase 3 — Architecture

Cuore della mappa. Determina come è organizzato il progetto.

### 3.1 Manager singletons (sempre eseguita)
```
Grep: DontDestroyOnLoad(
```
Per ogni risultato:
- Quale classe lo chiama?
- In quale metodo (Awake? Start?)
- Lifecycle: si auto-istanzia o serve un GameObject in scena?

Compila la lista dei Manager con cross-scene lifetime.

### 3.2 Singleton pattern detection
```
Grep: public static.*Instance
Grep: private static.*instance
Grep: public static [A-Z][a-zA-Z]+ Instance
```
Distingui:
- **Classic Singleton MonoBehaviour** (con DontDestroyOnLoad)
- **Static class** (no MonoBehaviour, pura logica)
- **ScriptableObject Singleton** (asset-based)

### 3.3 ScriptableObject types (Standard+)
```
Grep: : ScriptableObject
Grep: CreateAssetMenu
```
Per ogni tipo trovato:
- Nome classe
- Menu name (da `CreateAssetMenu(menuName = "...")`)
- Conta asset di quel tipo: glob `Assets/**/*.asset` filtrato
- Identifica "database" patterns (es. `ItemDatabase` che contiene lista di `Item`)

### 3.4 Architecture pattern (Standard+)
Leggi `unity-patterns.md` → sezione "Architecture Patterns". Determina:
- ECS? (presenza di `IComponentData`, sistemi)
- MVC/MVP? (cartelle Models/Views/Controllers)
- Event-driven? (ScriptableObject events, C# events)
- Dependency Injection? (Zenject, VContainer)
- State Machine? (enum States + switch in Update, o GoF: classi `XxxState : BaseState`)
- Client/Server class split? (Netcode convention — vedi `unity-patterns.md`)

#### Stacked patterns: la norma nei progetti moderni

**Non cercare un singolo "pattern dominante".** I progetti Unity moderni — specialmente quelli netcode-centrici o DI-driven — combinano tipicamente **3+ pattern in stack**:

```
Esempio Boss Room:
┌────────────────────────────────────────┐
│ Layer 1: DI (VContainer)               │ ← composition root + scopes
│ Layer 2: State Machine GoF             │ ← ConnectionState + GameStateBehaviour
│ Layer 3: Client/Server class split     │ ← convention NGO-style
│ Layer 4: ScriptableObject Architecture │ ← GameEvent, IntVariable, Action SO
│ Layer 5: Pub/Sub MessageChannel        │ ← eventi tipizzati cross-system
└────────────────────────────────────────┘
```

Strategia documentazione:
- **Elenca tutti i pattern presenti**, ordinati per quanto pervasivo è il pattern nel codebase
- Per ognuno, specifica **a che layer del progetto opera** (architettura globale, gameplay, UI, networking, etc.)
- Spiega **come interagiscono**: es. "DI fornisce le dependencies, gli stati FSM le iniettano via `[Inject]`, il client riceve messages via NetworkedMessageChannel"
- Solo se il progetto usa **un solo pattern pulito** (raro, di solito prototipi/tutorial), usa la dicitura "pattern dominante"

Anti-pattern documentazione: scrivere "il progetto usa MVC" quando in realtà usa MVC solo per UI ma il resto è ECS + Singleton. È fuorviante.

### 3.5 Critical systems (Standard+)

**Promosso da Deep a Standard**: questi sistemi sono essenziali per orientarsi anche in mappe non profonde — specialmente in progetti netcode-centrici o con sistemi save complessi.

Identifica e mappa:
- **Save system**: dove vive? PlayerPrefs? JSON? Easy Save? Custom binary? (Sempre rilevante)
- **Input flow**: legacy (`Input.GetKey`) o new (`InputAction`)? Il grep delle chiamate dice cosa il codice usa davvero; cosa è abilitato lo decide il Player setting «Active Input Handling» (Old / New / Both). A file l'indizio è il campo `activeInputHandler` di `ProjectSettings/ProjectSettings.asset`, i cui valori non sono documentati: da verificare (dic 2026), marca `[?]`
- **Audio system**: AudioSource sparsi, AudioManager centrale, middleware (FMOD/Wwise)?
- **UI framework**: uGUI? UI Toolkit? entrambi?
- **Networking**: nessuno, Mirror, Photon, Netcode for GameObjects? (Sempre rilevante se presente — è metà del progetto)

### 3.6 DI Registrations (Standard+ se DI framework rilevato)

> **Fase 3.6 ≠ topic 3.6.** Questa fase scrive nel **topic 3** (`map/3-architecture.md`, blocco DI). Il topic 3.6 è il VR e nasce dalla fase 3.7.

Se il progetto usa VContainer / Zenject / altri DI framework:
- Trova il **composition root** (es. `ApplicationController : LifetimeScope` per VContainer, `MonoInstaller` per Zenject)
- Estrai la lista di registrazioni: cosa è Singleton, cosa è Transient, cosa è Component
- Identifica eventuali **sub-scope** (es. `GameStateBehaviour : LifetimeScope` = scope per scena)
- Documentare nel topic 3 (`map/3-architecture.md`, blocco DI)

Esempio formato:
```
| Tipo | Lifetime | Note |
|---|---|---|
| MessageChannel<T> | Instance | Pub/sub locale |
| ConnectionManager | RegisterComponent | FSM connessione |
| ProfileManager | Singleton | Multi-profilo |
```

### 3.7 VR / Interaction (SOLO se XR rilevato in Phase 1.3)

Esegui questa fase **solo** se Phase 1.3 ha rilevato un plugin/SDK XR reale (`com.unity.xr.management`/openxr/meta-openxr/interaction.toolkit/hands, il vecchio `oculus`, o un SDK vendor). `com.unity.modules.xr` da solo **non basta** (built-in di ogni progetto). Altrimenti salta (progetto non-VR → topic 3.6 = `n/a` in INDEX, nessun file). **Fase 3.7 → topic 3.6** (`map/3.6-vr-interaction.md`). Leggi la sezione **XR / VR / Hand-tracking** di `unity-patterns.md` per riconoscere le famiglie senza catalogarle.

Detection generica (grep, non per-SDK):
```
Grep: OVRCameraRig|XROrigin            # rig / tracking origin
Grep: OVRSkeleton|OVRHand|XRHand       # sistema mani / hand-tracking
Grep: XRGrabInteractable|XRRayInteractor|XRPokeInteractor   # interaction tools XRI
Grep: \.Contains\("Hand"|tag ==        # gating input fisico → gameplay (physics-VR)
Grep: AddForce|AddImpulse              # meccanica velocità mano → impulso
```

Mappa, in §3.6, **solo** ciò che esiste (campi SDK-agnostici): rig, sistema mani (+ da dove vengono i collider/capsule), interaction tools, **meccanica input→gameplay**, accoppiamenti fragili.

⚠️ **Limite del grep**: nomi reali delle ossa/capsule e capsule generate a runtime dallo skeleton **non sono nel codice** → si scoprono solo in Play. Marca quei fatti `🎮[RUNTIME]` nel file del topic invece di indovinarli. Non concludere "il sistema mani non esiste" da un grep vuoto: spesso è runtime-only.

---

## Phase 4 — Asset Systems

Come Unity carica le risorse a runtime.

### 4.1 Resources folder (sempre)
```
Glob: Assets/Resources/
```
- Esiste? Conta asset dentro
- Se ha >50 asset, è un anti-pattern (tutto incluso nel build sempre)

### 4.2 Addressables (sempre)
```
Glob: Assets/AddressableAssetsData/
Glob: Assets/**/AddressableAssetGroups/
```
Se esistono:
- Sistema Addressables attivo
- Cerca `Addressables.LoadAssetAsync` nel codice per pattern d'uso

### 4.3 AssetBundles custom (Standard+)
```
Grep: AssetBundle.LoadFromFile
Grep: AssetBundleManifest
```
Se presenti, sistema custom o legacy.

### 4.4 Streaming & remote (Deep)
```
Grep: UnityWebRequest
Grep: WWW.LoadFromCacheOrDownload
```
Asset scaricati a runtime → flag importante per architettura.

---

## Phase 5 — Conventions & Lessons (Standard+)

Combinazione di rilevamento automatico + (se possibile) input utente.

### 5.1 Naming conventions (auto-rilevabili)
Osserva pattern dall'output di Glob/Grep:
- Suffix per ScriptableObject (es. `WeaponSO`, `Weapon_SO`, `WeaponConfig`, o nessuno)?
- Prefix per prefab (es. `pref_Enemy`, `Enemy_Prefab`)?
- Convenzione Server/Client split (es. `ServerXxx`/`ClientXxx`)?
- Partial class pattern (`X.cs` + `X.Client.cs`)?
- Namespace convention (es. `MyCompany.Project.Area`)?
- Folder structure convention?

### 5.2 "Cosa non toccare" — modalità interattiva
Se l'utente è disponibile, chiedi:
- "Ci sono parti del codice fragili o legacy da non toccare?"
- "Ci sono file generati che non vanno modificati a mano?"
- "Asset critici (es. master config) che richiedono attenzione?"

### 5.2.bis "Cosa non toccare" — senza utente (sessione non interattiva)

Sessione non interattiva = **nessuno a cui chiedere**: sessione lanciata con `-p`, subagent, job in background. Non è la modalità di permessi «auto»: lì l'utente c'è, e le domande della 5.2 si fanno.

Se l'utente NON è disponibile, inferisci da evidenze del codice e marca **esplicitamente come speculativo**:

| Segnale rilevato | Inferenza per §"NOT touch" |
|---|---|
| FSM con molti stati interconnessi | "Aggiungere stati richiede aggiornare tutte le transizioni" |
| DI Configure() con ordine specifico | "L'ordine delle registrazioni è significativo" |
| Partial classes (`.Client.cs`) | "Pattern partial — non spostare in classe separata" |
| Singleton + lookup statico | "Modifiche all'API singleton richiedono touch di tutti i caller" |
| Embedded local package | "Codice del progetto, non upstream — modifiche restano locali" |
| NetworkObject registration list | "Aggiungere/rimuovere prefab richiede registrazione esplicita" |

Prefisso ogni entry con `**[Inferito]**:` per chiarezza.

### 5.3 Lessons learned

Se l'utente è disponibile, chiedi. Altrimenti, in sessione non interattiva, applica la regola "**tracciabilità all'osservazione**":

#### Cosa va in §7 Lessons (sessione non interattiva: ammesso solo se tracciabile)

Una lesson "inferita" è ammessa **solo se** è tracciabile a un'osservazione concreta del codice. Marca con `**[Inferito]**:` e cita l'evidenza:

✅ Ammesso: *"`[Inferito]` Tutte le scene transition di gameplay passano da `SceneLoaderWrapper.Instance.LoadScene(...)` (rilevato in 6 call site). Bypassare il wrapper rompe la sincronizzazione netcode."*  
✅ Ammesso: *"`[Inferito]` `useNetworkSceneManager: true` è il default per tutto tranne il bootstrap (osservato in 5/6 call site). `false` solo per `MainMenu` da `OfflineState`."*  
❌ NON ammesso: *"Il codice è ben organizzato"* (giudizio, non osservazione)  
❌ NON ammesso: *"Probabilmente conviene usare Addressables"* (raccomandazione, non lesson)

#### Differenza tra §7 Lessons e §8 NOT touch

Le due sezioni sembrano simili ma hanno scopo diverso:

| | §7 Lessons Learned | §8 Things to NOT touch |
|---|---|---|
| **Scopo** | "Come si lavora con successo qui" | "Cosa rompi se lo modifichi senza pensarci" |
| **Esempio** | "Usare SceneLoaderWrapper, non SceneManager diretto" | "ApplicationController.Configure(): ordine registrazioni significativo" |
| **Trigger senza utente** | Pattern d'uso ricorrente osservato | Complessità/fragilità rilevata dal codice |
| **Sezione tracciabile?** | Sì (con `[Inferito]` + evidenza) | Sì (mappata da 5.2.bis tabella segnali→inferenze) |

In dubbio: se è "come fare X correttamente" → §7. Se è "cosa NON modificare alla leggera" → §8.

#### Fallback se non hai abbastanza evidenze

Se senza utente non emergono pattern d'uso ricorrenti tracciabili, scrivi nella sezione 7:
> *"Sezione popolata dal team col tempo. Auto-generata: nessuna lessons learned tracciabile in questa pass."*

Meglio sezione esplicita-vuota che speculazione.

---

## Phase 6 — Genera la cartella `pmap/`

Genera la cartella `pmap/` nella location scelta (domanda «Location» del setup), dai template (dettaglio → `../unity-project-mapper-setup/references/discovery-mode.md` Step 4):
- `INDEX.md` da `assets/index_template.md` — always-on. Frontmatter (Location, Depth, Mode, Scene, MCP, Auto-update, Date) + routing con **copertura** ⬜/🟡/✅ per topic + "DA QUI". La copertura vive SOLO qui.
- `map/N-topic.md` da `assets/topic_template.md` — **un file per topic esplorato**, mai un MAP unico. In modo Seed crea solo i file dei topic esplorati; i restanti restano ⬜ in INDEX senza file. Topic oltre ~6000 c → sotto-topic `map/N.M-….md` (2.5 → un file per scena; 3 → un file per critical system).
- `STATUS.md` + `STATUS.archive.md` da `assets/project_status_template.md` — STATUS solo task corrente; backlog/idee/aree Grow (in Seed: i topic ⬜) → archivio.
- `CHANGELOG.md` da `assets/changelog_template.md` — prima riga "Mappa generata".

Topic condizionali: 2.5 Scene composition (solo se Scene mapping = on) e 3.6 VR (solo se XR) → se non applicabili `n/a` in INDEX, nessun file.

Quali topic compilare in base alla depth:

| Depth / Mode | Fasi incluse |
|---|---|
| **Seed** (Progressive) | Phase 0: 1 (+1.3.bis), 2.1, 2.3 → `map/1-metadata.md` + `map/2-scene-flow.md`. Resto = ⬜ in INDEX, nessun file |
| Quick | 1 (+ 1.3.bis), 2.1-2.3, 3.1, 4.1-4.2 |
| Standard | 1 (+ 1.3.bis), 2, 3 (include 3.5; fase 3.6 se c'è DI; fase 3.7 se XR → topic 3.6), 4, 5 (auto-detect) |
| Deep | Tutte |
| Scene Composition (§2.5) | Inclusa in Deep; oppure on-demand (Grow) quando Scene mapping = on e un task tocca una scena |

In modo **Progressive**, un topic ⬜ si espande coi task (Grow) eseguendo la fase pertinente. In INDEX diventa ✅ solo a fase completata; finché resta qualcosa è 🟡 e il file chiude con la riga `Da esplorare:` (criterio dei marcatori → `references/grow.md`).

Salva in: `pmap/` sotto la location scelta (`<root>/pmap/` o `<root>/.claude/pmap/`).

---

## Costo

Qui non ci sono numeri: non esistono misure, e il costo dipende da quanto è grande il progetto. Vale l'ordine in cui le fasi sono scritte: le prime costano poco e orientano molto (Phase 1 è qualche file di settings); la scene composition (fase 2.5) è il punto più caro, per questo è opt-in e a scope stretto. Il Seed spende solo Phase 1 + 2.1 + 2.3 e rimanda il resto ai task che lo toccano. Ciò che si spende una volta lo ammortizzano le sessioni successive, che leggono la mappa invece di riesplorare.

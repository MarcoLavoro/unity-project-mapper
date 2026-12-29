# MCP Extraction — leggere il progetto dall'editor invece che dai file

Si apre quando in INDEX c'è `MCP: on` (domanda «MCP» del setup) **e l'Unity Editor è aperto** con un server MCP collegato. In quel caso preferisci i tool MCP al parsing dei file `.unity`/`.prefab`/`.asset`: l'Editor risolve già le reference, quindi niente catena `fileID→nome→guid→asset`, niente errori di parsing, niente guid grezzi in contesto.

MCP è un acceleratore, non un requisito: senza server, o a editor chiuso, tutto il mapping si fa a file (`references/discovery-protocol.md`; per le scene il Ramo B della fase 2.5).

## Quale server MCP

I nomi di tool di questo file (`Unity_ManageEditor`, `Unity_ManageScene`, …) sono quelli del server che i template di questo sistema registrano come **`unity-mcp`**: il server MCP in-Editor del package `com.unity.ai.assistant`. In Claude Code il nome completo di un tool è `mcp__<nome server>__<tool>`, quindi `mcp__unity-mcp__Unity_ManageEditor`. Da quel nome dipendono tre cose: le chiamate, l'allowlist dei permessi nei settings e il `matcher` dell'hook `assets/preflight-play.ps1`.

- **Quel server è deprecato.** Unity ha deprecato il server MCP in-Editor di `com.unity.ai.assistant` a favore del **Unity CLI**, che ha una sua modalità MCP (`unity pipeline install`, poi `unity mcp configure claude`) e comandi diretti (`unity command`, `unity eval`). Per pilotare un editor in esecuzione il CLI chiede Unity 6.0 LTS o successivo. Migrare è una decisione dell'utente, da prendere a task chiuso (`assets/runcommand-template.md`, divieto 5).
- **I nomi dei tool del server CLI non sono documentati** — da verificare (dic 2026). Non dare per scontato che siano gli stessi: guarda l'elenco dei tool della sessione e mappali per funzione (stato dell'editor · gerarchia di scena · componenti di un oggetto · build settings · esecuzione di codice). Se i nomi cambiano, vanno aggiornati anche l'allowlist e il matcher dell'hook.
- **Altri server Unity MCP** (di terze parti) hanno nomi e parametri propri: stessa regola, si mappa per funzione leggendo le descrizioni dei tool.
- **Nessun tool Unity nella sessione** → MCP non disponibile: parsing a file. Non proporre installazioni a metà task; la scelta `MCP: on/off` resta dell'utente (`unity-project-mapper-setup`, riconfigurazione §D).

## Pre-check: MCP è davvero disponibile?

```
Unity_ManageEditor (Action: GetState)
```
- `success: true` + `IsPlaying`/`ApplicationPath` presenti → MCP attivo, procedi.
- Errore / nessuna risposta → MCP NON disponibile. Fallback al parsing a file. Non bloccare.

Nota: se `IsCompiling: true` o `IsUpdating: true`, aspetta o riprova — i dati possono essere incoerenti durante la compilazione.

## Mappatura tool MCP → fasi discovery

| Serve | Tool MCP | Note token |
|---|---|---|
| Metadata + taxonomy asset (Phase 1–2) | `Unity_GetProjectData` con `maxOutputChars`, `maxAssetItems`, `maxTaxonomyDepth` | **Budget built-in**: tronca da solo ("Showing N of M"). Parti basso (es. `maxTaxonomyDepth:2`) e allarga solo se serve |
| Render pipeline attiva (fase 1.2) | `Unity_RunCommand` che logga `GraphicsSettings.currentRenderPipeline` | `null` = Built-in. Dall'editor è la risposta certa; a file è un indizio |
| Struttura scena (fase 2.5) | `Unity_ManageScene` (Action: `GetHierarchy`, `Depth: N`) | Nomi risolti, **zero guid**. Usa `Depth` basso (1–2) per orientarti, full solo su scena critica |
| Scene attive nel build | `Unity_ManageScene` (Action: `GetBuildSettings`) | Sostituisce la lettura di `EditorBuildSettings.asset`. Con i Build Profile di Unity 6 la lista effettiva può essere quella del profilo attivo (fase 2.2) |
| Cablaggi `[SerializeField]` (fase 2.5, wiring) | `Unity_ManageGameObject` (action: `get_components`, `include_non_public_serialized: true`) | **Il punto chiave**: ritorna i campi privati serializzati risolti. SOLO su oggetti critici |
| Trovare oggetti per nome/tag | `Unity_ManageGameObject` (action: `find`) | Per individuare gli oggetti critici prima di estrarne i componenti |
| Manager/Singleton, script | `Unity_Grep` / `Unity_FindInFile` | Equivalente MCP di grep nel codice |

## Estrazione wiring — disciplina (CRITICO per il token)

`get_components` è **1 call per oggetto**. Senza disciplina = blowout.

1. **Solo scene critiche**, decise con l'utente (non tutte). Per VR/UI: la/le scene con canvas WorldSpace, gaze, interactor.
2. **Solo oggetti critici** dentro la scena: prima `GetHierarchy(Depth basso)` per vedere l'albero, poi `find`/`get_components` SOLO sui nodi che contano (UI root, manager, wiring hub). Mai dump di tutti i GameObject.
3. **Cap la tabella** cablaggi: i campi che puntano a qualcosa di significativo (altri oggetti/asset), non ogni primitivo.
4. **Marca incerti** con `[?]` se la reference non è chiara.

## Opzione avanzata: digest calcolato in-editor

Per scene grandi, invece di N round-trip `get_components`, esegui UN comando che cammina la scena DENTRO Unity e ritorna un digest compatto già filtrato (compute-at-source, come fa `GetProjectData` per gli asset):

```
Unity_RunCommand  →  routine editor che emette solo:
  "Oggetto → Componente → campo [SerializeField] → target risolto"
  per i soli MonoBehaviour con reference cross-object.
```

Vantaggio: 1 call, output distillato, niente streaming di JSON componenti grezzo. Usare quando la scena ha molti oggetti e il parsing per-oggetto costerebbe troppo. Il comando si scrive partendo da `assets/runcommand-template.md` (forma obbligatoria della classe e divieti già pagati): se non sai costruirlo in sicurezza, resta su `get_components` mirato.

## Snapshot → commit (la mappa è la cache)

Genera il wiring via MCP **una volta** (editor aperto), poi **scrivilo nel topic 2.5** (`map/2.5-scene-composition.md`, o il file della scena `map/2.5.N-<scena>.md`), in stile voce: una riga di tabella per cablaggio. Le sessioni future — anche a editor chiuso, anche in CI — leggono la mappa e non ri-estraggono nulla. Il costo MCP è one-time; la mappa committata lo ammortizza.

## Limite: `Unity_Grep` cerca solo sotto `Assets/`

`Unity_Grep` / `Unity_FindInFile` NON vedono `Packages/`. Per i package **esterni** (upstream) va bene: non si mappano comunque.

**Eccezione condizionale** — solo se la fase 1.3.bis ha rilevato un **embedded local package** (cartella sotto `Packages/` con `package.json`, codice del progetto): quel codice va mappato ma MCP Grep non lo trova. In quel caso, e **solo** in quel caso, usa il grep/read del filesystem per cercare dentro `Packages/<nome-embedded>/`. Se non ci sono embedded package (caso normale), ignora `Packages/` del tutto.

## ⚠️ Secret nei valori serializzati — NON copiarli nella mappa

`get_components(include_non_public_serialized:true)` restituisce **anche i valori dei campi stringa**, che possono contenere segreti: URL con token (`...&token=...`), API key, endpoint privati, credenziali. Caso già visto: un campo URL serializzato che conteneva un link di download con il suo access token.

Regole per il topic 2.5:
- Documenta i campi **reference** (campo → oggetto/asset target) e i primitivi strutturali (bool/enum/int che spiegano il comportamento).
- **NON copiare** valori-stringa che possono essere secret/URL-con-token/key. Scrivi `[valore omesso: possibile secret]` o il nome del campo senza il valore.
- La mappa è spesso **committata**: tutto ciò che ci scrivi finisce in git. Tratta i valori stringa come potenzialmente sensibili.

## Cosa NON fare

- ❌ Stampare ogni GameObject/guid di una scena. I guid non servono a Claude, i nomi sì.
- ❌ `GetHierarchy(Depth: -1)` su una scena enorme per "vedere tutto".
- ❌ `get_components` in loop su centinaia di oggetti.
- ❌ Copiare valori-stringa sensibili (URL con token, key) nella mappa committata.
- ❌ Usare MCP per dati che la mappa già contiene (è già la cache).

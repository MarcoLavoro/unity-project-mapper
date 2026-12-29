# Template topic — un file per topic in `map/`

> Ogni blocco sotto (tra le righe `=== map/… ===`) diventa **un file separato** in `pmap/map/`. Mai un file unico.
> Crea solo i file dei topic esplorati; gli altri restano ⬜ in INDEX senza file (mai un file-segnaposto).
> Topic esplorato in parte (🟡) → ultima riga del file: `Da esplorare: <sottofasi mancanti>`. Si toglie quando la fase è completa (✅).
> **Stile voce** (obbligatorio): `` `File.cs:riga` — sintesi ≤ ~120 c `` (per scene/prefab: `Scena › Oggetto › Componente.campo`). Tabelle e bullet, niente paragrafi, niente esempi generici.
> **Tetto ~6000 c per file**: oltre → sotto-topic `map/N.M-nome.md` + riga di routing in INDEX.
> Header di ogni file: `# N · Titolo` + una riga `> Updated: {{DATE}} · Routing → ../INDEX.md`.
> `🎮[RUNTIME]` = fatto verificabile solo in Play: marcalo inline, non indovinarlo dal codice. `[?]` = reference incerta.
> **Segreti**: mai copiare valori-stringa sensibili (URL con token, key) → `[valore omesso: possibile secret]`. La mappa finisce in git.

=== map/1-metadata.md ===

# 1 · Metadata

| Campo | Valore |
|---|---|
| Unity version | {{UNITY_VERSION}} ({{LTS_O_NO}}) |
| Render pipeline | {{RENDER_PIPELINE}} |
| Input system | {{INPUT_SYSTEM}} |
| Target platforms | {{TARGET_PLATFORMS}} |
| Product / bundle version | {{PRODUCT_NAME}} · {{BUNDLE_VERSION}} |

Package che cambiano come si lavora (non tutti):
- `{{PACKAGE}}` {{VER}} — {{ROLE}}

Embedded package (codice del progetto sotto `Packages/`, non upstream):
- `Packages/{{NAME}}/` — {{COSA_CONTIENE}}

=== map/2-scene-flow.md ===

# 2 · Scene flow / inventory

- Entry scene: `{{ENTRY_SCENE_PATH}}`
- Scene loading: `{{File.cs}}:{{LINE}}` — {{API_O_WRAPPER}} · {{CONVENZIONE}}

Boot (una riga per passo, frecce):
- `{{Scena}}.unity` → `{{Manager}}.{{Init}}` → `{{LOAD_API}}("{{NEXT}}")`

| Scene | Path | Ruolo (una riga) | In build |
|---|---|---|---|
| {{SCENE}} | `{{PATH}}` | {{ROLE}} | {{SI_NO}} |

=== map/2.5-scene-composition.md ===

# 2.5 · Scene composition  *(solo se Scene mapping = on; altrimenti `n/a` in INDEX, nessun file)*

> Solo scene **build-enabled**, solo **oggetti critici** (manager, UI root, wiring hub): mai dump di tutti i GameObject. Via MCP se on (`references/mcp-extraction.md`), altrimenti parse YAML.
> Un blocco `## Scena` per scena mappata. File oltre ~6000 c → un file per scena `map/2.5.N-<scena>.md` (questo resta mini-indice scena → file).

## `{{SCENE_PATH}}`

Albero (oggetti rilevanti, max ~15 righe):
```
{{GAMEOBJECT_TREE}}
```

| Oggetto | Componente | Campo | → Target |
|---|---|---|---|
| {{OBJ}} | {{COMPONENT}} | `{{FIELD}}` | {{TARGET_OBJ_O_ASSET}} |

=== map/3-architecture.md ===

# 3 · Architecture

Pattern in stack (dal più pervasivo; una riga ciascuno):
- {{PATTERN}} — layer {{DOVE_OPERA}} — `{{File.cs}}`

Manager cross-scene (`DontDestroyOnLoad`), in ordine di init:

| # | Manager | `file:riga` | Ruolo (una riga) | Dipende da |
|---|---|---|---|---|
| 1 | {{NAME}} | `{{FILE}}` | {{ROLE}} | {{DEPS}} |

DI *(solo se VContainer/Zenject)*: composition root `{{File.cs}}:{{LINE}}` · sub-scope `{{SUBSCOPE}}`

| Tipo | Lifetime | Note |
|---|---|---|
| {{TYPE}} | {{LIFETIME}} | {{NOTE}} |

Critical systems (uno per riga; se uno cresce → `map/3.N-nome.md`):
- 3.1 Save: `{{FILE}}:{{LINE}}` — {{STRATEGIA}} · trigger {{QUANDO}} · path runtime `{{PATH}}`
- 3.2 Input: `{{FILE}}` — {{LEGACY_NEW_HYBRID}} · action map `{{PATH}}`
- 3.3 Audio: `{{FILE}}` — {{MANAGER_POOLED_FMOD}} · mixer `{{PATH}}`
- 3.4 UI: `{{FILE}}` — {{UGUI_UITOOLKIT}} · {{PATTERN}}
- 3.5 Networking: `{{FILE}}` — {{NESSUNO_NGO_MIRROR_PHOTON}} · {{TOPOLOGIA}}

=== map/3.6-vr-interaction.md ===

# 3.6 · VR & interaction  *(solo se XR rilevato; altrimenti `n/a` in INDEX, nessun file)*

> Campi SDK-agnostici: conta la meccanica input→gameplay, non l'SDK.

- Rig / camera XR: `{{PREFAB_O_SCENA}}` — {{LOADER}} · tracking origin {{ORIGIN}}
- Sistema mani: `{{FILE}}` — {{SKELETON}} · origine collider/capsule {{DA_DOVE}} {{🎮[RUNTIME]_SE_SOLO_IN_PLAY}}
- Interaction tools: {{POKE_RAY_GRAB_DIRECT}} — `{{FILE}}`
- Input → gameplay: `{{FILE}}:{{LINE}}` — {{COME_L_INPUT_DIVENTA_AZIONE}}
- Accoppiamenti fragili: `{{FILE}}:{{LINE}}` — {{NOMI_HARDCODED_ASSUNZIONI_RUNTIME}}

=== map/4-scriptable-objects.md ===

# 4 · ScriptableObject types

| Type | `file` | Asset menu | N asset | Scopo (una riga) |
|---|---|---|---|---|
| {{TYPE}} | `{{FILE}}` | {{MENU}} | {{N}} | {{PURPOSE}} |

=== map/5-asset-loading.md ===

# 5 · Asset loading

| Strategia | Stato | Dove (`file` / cartella) | Note (una riga) |
|---|---|---|---|
| Resources | {{N_ASSET}} | `Assets/Resources/` | {{NOTE}} |
| Addressables | {{ATTIVO_O_NO}} | `{{PATH}}` | {{GRUPPI_PROFILI}} |
| AssetBundles | {{USATO_O_NO}} | `{{FILE}}` | {{NOTE}} |
| Streaming / remote | {{USATO_O_NO}} | `{{FILE}}` | {{NOTE}} |

=== map/6-conventions.md ===

# 6 · Conventions

- ScriptableObject: {{SUFFIX_PATTERN}}
- Prefab: {{PREFIX_PATTERN}}
- Server/Client split · partial · namespace: {{CONVENZIONE}}

Cartelle (solo primo livello sotto `Assets/`, una riga ciascuna):
- `Assets/{{DIR}}/` — {{PURPOSE}}

=== map/7-lessons.md ===

# 7 · Lessons / gotcha

> Solo fatti tracciabili. `[Inferito]` se dedotti dal codice (cita l'evidenza). Una riga ciascuno.

- `{{FILE}}:{{LINE}}` — {{LESSON}}

=== map/8-not-touch.md ===

# 8 · Things to NOT touch

- `{{PATH}}` — {{REASON}}

=== map/9-quick-lookup.md ===

# 9 · Quick-lookup "dove sta..."

| Cerchi | Vai a |
|---|---|
| Entry point applicazione | `{{FILE}}` + scena `{{ENTRY_SCENE}}` |
| Aggiungere {{FEATURE_TYPE}} | {{PATTERN_UNA_RIGA}} |
| Cambiare scena | `{{SCENE_LOAD_API}}` |
| Evento globale (pub/sub) | `{{EVENT_SYSTEM}}` |
| Save / load | `{{SAVE_API}}` |
| Config bilanciamento | `{{CONFIG_ASSET_PATH}}` |
| HUD / UI gameplay | `{{UI_FOLDER}}` |
| Input giocatore | `{{INPUT_HANDLER}}` |
| Spawn / pooling | `{{POOLING_API}}` |
| Cheat / debug | `{{DEBUG_FOLDER}}` |

# PROJECT INDEX

> Unico file **always-on** di unity-project-mapper: letto ogni sessione → magro (~3000 c, tetto 4000).
> Architettura → un file per topic in `map/` (Read solo quelli che il task tocca). Task corrente → `STATUS.md`. Backlog/idee/chiusi → `STATUS.archive.md` (solo `Grep`). Storia → `CHANGELOG.md` (solo `Grep` sulla sigla `uNN`).

Location: {{LOCATION}} · Depth: {{DEPTH}} · Mode: {{MODE}} · Scene: {{SCENE_MAPPING}} · MCP: {{MCP}} · Auto-update: {{AUTO_UPDATE}}
Project: {{PROJECT_NAME}} · Updated: {{DATE}}

## 📍 DA QUI

> 1-2 righe: cosa si sta facendo ADESSO + prossimo passo. Dettaglio → `STATUS.md`.

{{TASK_CORRENTE_BREVE}}

## Routing — "per X → leggi"

> Copertura: ⬜ non esplorato · 🟡 parziale · ✅ esplorato. **⬜ ≠ "non esiste"**: non ancora mappato → espandi (Grow).
> Ogni file di `map/` ha una riga qui. Sotto-topic (`map/N.M-….md`, es. una scena o un critical system) = una riga ciascuno.

| Topic | Dove | Cop. |
|---|---|---|
| 1 · Metadata (Unity ver, RP, input, package) | map/1-metadata.md | {{C1}} |
| 2 · Scene flow / inventory | map/2-scene-flow.md | {{C2}} |
| 2.5 · Scene composition (wiring [SerializeField]) — *solo se Scene mapping = on* | map/2.5-scene-composition.md | {{C2_5}} |
| 3 · Architecture (manager, DI, pattern, critical systems) | map/3-architecture.md | {{C3}} |
| 3.6 · VR & interaction — *solo se XR* | map/3.6-vr-interaction.md | {{C3_6}} |
| 4 · ScriptableObject types | map/4-scriptable-objects.md | {{C4}} |
| 5 · Asset loading | map/5-asset-loading.md | {{C5}} |
| 6 · Conventions | map/6-conventions.md | {{C6}} |
| 7 · Lessons / gotcha | map/7-lessons.md | {{C7}} |
| 8 · Things to NOT touch | map/8-not-touch.md | {{C8}} |
| 9 · Quick-lookup "dove sta..." | map/9-quick-lookup.md | {{C9}} |

> Topic 2.5 e 3.6 condizionali: se non applicabili marcali `n/a` (nessun file). Topic ⬜ = file non ancora creato.
> 🎮[RUNTIME] = fatto verificabile solo in Play (es. nomi ossa/capsule hand-tracking). Non grepparlo: il codice non lo dice.

*Generato da unity-project-mapper-setup. Per riconfigurare/spostare: "riconfigura unity-project-mapper".*

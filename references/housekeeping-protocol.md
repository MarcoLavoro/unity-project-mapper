# Housekeeping Protocol — potatura, split e archivio dei file pmap

Tre ingressi, tre comportamenti. Apri solo la sezione che ti riguarda.

| Ingresso | Conferma | Ambito |
|---|---|---|
| `PMAP SFORATO` (hook dopo una scrittura) | **No**: è parte della scrittura | Solo il file segnalato → §Alla scrittura |
| `PMAP GONFIO` (hook all'avvio) | **Sì**: prima si chiede | Tutti i file segnalati, dopo il sì |
| «leggi INDEX ed esegui HOUSEKEEPING» | Già data | Tutta `pmap/` |

## Alla scrittura (`PMAP SFORATO`)

Il file è già in contesto: potare ora costa poco, rimandare costa una rilettura e una domanda all'utente.

1. Finisci le modifiche in corso su quel file, poi pota **una volta sola**.
2. **Solo il file segnalato.** Altri file gonfi li segnala l'hook all'avvio.
3. Sezione per file: `INDEX.md` → §A · `STATUS.md` → §B · `CHANGELOG.md` → §C · `map/*.md` → §D · righe-paragrafo → §E.
4. Portalo **sotto con margine (~80% della soglia)**: a filo, la scrittura dopo sfora di nuovo.
5. Vale la Regola d'oro: si sposta, non si perde. Riga in CHANGELOG solo se cambia la struttura (topic spezzato, voci archiviate).
6. Tutto corrente, nulla da spostare senza perdere informazione → lascialo, dillo in una riga all'utente, non insistere.

## All'avvio (`PMAP GONFIO`)

L'avviso arriva a contesto vuoto, dove potare costa meno. **Non è un'autorizzazione**: prima di eseguire l'istruzione dell'utente esponi i file segnalati e chiedi «housekeeping ora, o procedo col task e rimando?». Si chiede perché a volte non si può: refactor della mappa aperto, hotfix urgente, `pmap/` con modifiche non committate da un'altra sessione. Se rimanda: procedi col task, non riproporlo a ogni turno e non aprire questo file. Su sì: §A-§E per ogni file segnalato.

Obiettivo unico: pmap **modulare, indicizzato, token-efficiente** (Regole in SKILL.md). Regole di crescita per file:
- `INDEX.md` → always-on, letto ogni sessione → deve restare MAGRO.
- `map/N-topic.md` → un file per topic; oltre soglia si spezza in sotto-topic.
- `STATUS.md` → solo task corrente; tutto il resto va in `STATUS.archive.md`.
- `CHANGELOG.md` → APPEND-ONLY → **non si pota mai**; finestra live piccola + archivio (2-tier).

## Soglie in caratteri (le vere vivono in `assets/housekeeping-check.ps1`)

| File | Soglia | Oltre soglia → azione |
|---|---|---|
| `INDEX.md` | ~4000 c | POTARE (§A) |
| `STATUS.md` | ~3000 c | SPOSTARE in `STATUS.archive.md` (§B) |
| `map/*.md` (ognuno) | ~6000 c | SPEZZARE in sotto-topic (§D) |
| `CHANGELOG.md` | ~20000 c | ARCHIVIARE il vecchio in `CHANGELOG.archive.md` (§C) |
| riga in INDEX/STATUS/map | ~300 c | RISCRIVERE come `File.cs:riga` + sintesi (§E) |
| `MAP.md`, `STATUS-NOW.md`, `STATUS-REF.md` presenti | — | MIGRARE al layout modulare (§D) |

Caratteri e non righe: il costo in token segue i caratteri; righe lunghe sfuggono a una soglia in righe.

## Regola d'oro

NIENTE di **orientativo** si perde: si **SPOSTA**. Prima di cancellare una voce da INDEX/STATUS, VERIFICA che la riga titolo-livello esista già nel CHANGELOG o in `STATUS.archive.md` con `Grep "uNN"` (o keyword/data) — **mai leggerli interi**. Se manca → prima appendila, poi pota.

Cosa vive dove:
- **Struttura** cambiata → `map/N-topic.md` (permanente).
- **Traccia** dell'update → riga titolo-livello in `CHANGELOG.md` (permanente, 1 riga).
- **Lavoro non corrente** (backlog, domande, idee, aree Grow, task chiusi) → `STATUS.archive.md`.
- **Dettaglio di lavoro** (verifica Play, tentativi, narrativa) → `STATUS.md` finché il task è vivo; a task CHIUSO+verificato Play è **transiente → si scarta**, resta una riga-puntatore in archivio. Non va nel CHANGELOG.
- **Eccezione**: decisione grossa da conservare → `pmap/decisions/uNN.md`, linkata dalla riga CHANGELOG.

Mai toccare file di prodotto/scena in un task di housekeeping.

## §A — Potare `INDEX.md`

- "📍 DA QUI": 1-2 righe = corrente + prossimo passo. Catena storica inline (Prev uN…uM) → si CANCELLA (è nel CHANGELOG).
- Routing + copertura ⬜/🟡/✅: **NON togliere righe** (è la bussola); accorcia solo le descrizioni.
- Target: ~3000 c.

## §B — `STATUS.md` = solo task corrente

- Resta in STATUS: §Task corrente, §Trappole del task, §Bloccanti. Nient'altro.
- Tutto il resto → `STATUS.archive.md`, nella sezione giusta (Backlog · Domande aperte · Idee · Aree Grow · Chiusi). Inserisci in testa alla sezione (newest-first), una riga per voce.
- Task CHIUSI + verificati Play → UNA riga in §Chiusi: `data (uNN) — task — ✅ verificato Play — CHANGELOG uNN`. Il dettaglio verboso si scarta.
- `STATUS.archive.md` non si legge intero: si apre con `Read offset limit` sulla sezione o si cerca con `Grep`.

## §C — `CHANGELOG`: MAI potare, gestione a 2 livelli

- **APPEND**: leggi solo le prime ~5 righe (`Read offset=0 limit=5`), poi `Edit` ancorato sull'header: voce nuova subito sotto (newest-first).
- **CERCARE**: `Grep "uNN"` o `Grep "<keyword>"`. Grep È l'indice.
- `CHANGELOG.md` = finestra LIVE (~15-20 voci) + header "> Append-only. Storia completa → `CHANGELOG.archive.md`."
- Oltre ~20000 c: TAGLIA le voci vecchie e APPENDILE in testa all'archivio (crealo se manca). Non cambiare il testo delle voci spostate.
- NON creare un indice per-topic né shardare il CHANGELOG per argomento: append + grep non lo ripaga.

## §D — Spezzare topic e migrare il layout vecchio

**Topic oltre ~6000 c** (`map/N-topic.md`):
1. Individua i blocchi naturali. In Unity: topic 2.5 → una scena per file (`map/2.5.N-<scena>.md`); topic 3 → un critical system per file (`map/3.1-save.md`, `map/3.5-networking.md`…); altrove sottosezioni `###`.
2. Ognuno → `map/N.M-sottotopic.md`. Il file `map/N-topic.md` resta come mini-indice del topic (2-5 righe di puntatori) o sparisce se il routing basta.
3. In INDEX una riga di routing per ogni file nuovo, copertura copiata dal topic padre.

**`MAP.md` monolite** (layout precedente):
1. Leggilo una volta, sezione per sezione.
2. Ogni `## N. Titolo` → `map/N-titolo-kebab.md` (contenuto spostato, non rigenerato); `## 2.5` e `### 3.6` → file propri (`map/2.5-scene-composition.md`, `map/3.6-vr-interaction.md`). Sezione oltre ~6000 c → già spezzata in sotto-topic.
3. Applica §E mentre sposti (righe-paragrafo → stile voce; blocchi "Esempio:" del vecchio template → si tolgono).
4. INDEX: "Dove" da `MAP.md §N` a `map/N-….md`.
5. Verifica con `Grep` che nessun `MAP.md §` resti in INDEX, `CLAUDE.md`, STATUS. Poi elimina `MAP.md`.
6. Una riga in CHANGELOG: "MAP.md spezzato in map/".

**`STATUS-NOW.md` + `STATUS-REF.md`**: NOW → `STATUS.md`; REF → `STATUS.archive.md` (sezioni omonime). Elimina i due vecchi, aggiorna i puntatori in INDEX/`CLAUDE.md`.

**Dopo ogni migrazione di layout** → `unity-project-mapper-setup` `references/reconfigure-protocol.md` §F: regola "Mappa progetto" nel `CLAUDE.md` riallineata al template + hook `SessionStart`/`PostToolUse` verificati/installati. Automatico, report a fine.

## §E — Riscrivere le righe-paragrafo

Formato voce: `` `Assets/Scripts/Core/SaveManager.cs:120` — cosa fa / perché conta (≤ ~120 c) ``. Per scene/prefab: `Scena › Oggetto › Componente.campo → target`.
- Un paragrafo con più fatti → più bullet, uno per fatto.
- Togli narrativa ("abbiamo scoperto che…"), esempi generici, ripetizioni di ciò che dice il codice.
- Un fatto senza file? Tienilo solo se è una regola/gotcha (topic Lessons/NOT touch) o un fatto `🎮[RUNTIME]`, sempre in una riga.

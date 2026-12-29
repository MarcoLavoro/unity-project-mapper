# Grow e Update — far crescere la mappa un topic alla volta

Si apre quando il task tocca un topic ⬜/🟡, all'avviso `PMAP COPERTURA`, a fine task con auto-update, o quando l'architettura è cambiata. Valgono le Regole di SKILL.md.

## Perché esiste l'avviso `PMAP COPERTURA`

Misurato su 14 progetti: in Progressive la mappa cresceva quasi solo in lessons e quick-lookup (in un progetto l'86% dei caratteri aggiunti in tre settimane), mentre architettura e flusso restavano 🟡 dal giorno del seed. A fine task si annotava «cosa ho imparato» come lesson e il topic strutturale non veniva toccato. L'hook ora lo ricorda quando scrivi STATUS, CHANGELOG, lessons o quick-lookup: è il momento in cui codice e scene sono ancora in contesto.

## Quando si fa Grow

| Momento | Cosa fai |
|---|---|
| Durante il task, ti serve un topic ⬜/🟡 | Esplora **adesso** quel topic (passi sotto): ti serve per lavorare |
| Fine task, o `PMAP COPERTURA` | Per ogni topic elencato chiediti: «in questo task ho letto o modificato codice, scene o asset suoi?» **Sì** → scrivi ciò che hai già in contesto. **No** → ignora |

A fine task non si esplora apposta: si riversa quello che è già stato letto. Costa poche righe di scrittura, non una nuova lettura del progetto.

In handoff (contesto in esaurimento, consegna di fine sessione) non si fa Grow e non si scrive nei topic, nemmeno su `PMAP COPERTURA`: i topic toccati si annotano in `STATUS.archive.md` §Grow e li riversa la sessione dopo.

## I passi

1. **Solo quel topic.** Fase del protocollo da seguire (apri solo quella sezione di `discovery-protocol.md`: `Grep "^### N.M"` → `Read` con offset):

   | Topic | Fase | Topic | Fase |
   |---|---|---|---|
   | 1 Metadata | Phase 1 | 4 ScriptableObject | 3.3 |
   | 2 Scene flow | 2.1-2.4 | 5 Asset loading | Phase 4 |
   | 2.5 Scene composition | 2.5 | 6 Conventions | 5.1 |
   | 3 Architecture | 3.1, 3.2, 3.4-3.6 | 7 Lessons · 8 NOT touch | 5.2, 5.3 |
   | 3.6 VR & interaction | 3.7 | 9 Quick-lookup | nessuna: puntatori |

   Pattern da riconoscere → `unity-patterns.md`, solo la sezione che serve. Con `MCP: on` e editor aperto, scene e cablaggi si leggono con `mcp-extraction.md`, non parsando lo YAML.
2. **Scrivi** in `map/N-topic.md` (crealo se manca), stile voce. Oltre ~6000 c → sotto-topic (una scena, un critical system).
3. **Chiudi il file con la riga del residuo**: `Da esplorare: 3.5 save system, audio · 3.6 DI`. È ciò che dice alla sessione dopo da dove riprendere. Fase completata → togli la riga.
4. **INDEX**: marcatore e **data di oggi** sulla riga del topic; riga di routing per ogni file nuovo. La data si aggiorna a ogni scrittura nel topic, anche se il marcatore resta uguale.
5. **CHANGELOG**: una riga, `data (uNN) — topic — cosa è cambiato nella mappa — task`. Il dettaglio (verifica in Play, tentativi) sta in STATUS, non qui. Decisione grossa → `pmap/decisions/uNN.md` + riga col link.
6. **STATUS** (solo task corrente) e "DA QUI" in INDEX. Aree rimaste da esplorare (es. scene build-enabled non mappate) → `STATUS.archive.md` §Grow.

Non esplorare aree che il task non tocca. Topic ✅ → leggilo, non ri-esplorarlo.

## I marcatori

Questa tabella è l'unica fonte del criterio: template, protocollo di discovery e setup rimandano qui.

| Marcatore | Significa | Condizione verificabile |
|---|---|---|
| ⬜ | Mai esplorato | Il file `map/` non esiste (niente file-segnaposto) |
| 🟡 | Parziale | Il file esiste e ha la riga `Da esplorare:` |
| ✅ | Fase eseguita per intero alla depth di INDEX | Nessuna riga `Da esplorare:` |

🟡→✅ si guadagna completando la fase, non perché il file è lungo. Lessons, NOT touch e quick-lookup crescono per accumulo: restano 🟡 con la data, senza riga del residuo, e l'hook non li conta. Un 🟡 senza riga del residuo (mappe nate prima di questa regola) → aggiungila al primo Grow.

## Cosa va dove

| Hai capito… | Topic |
|---|---|
| Quali scene esistono, da dove parte il gioco, come si passa da una all'altra | 2 Scene flow |
| Cosa c'è in una scena e come è cablato (`[SerializeField]`, riferimenti) | 2.5 Scene composition |
| Manager, singleton, DI, un critical system (save, audio, input, rete) | 3 Architecture |
| Rig, mani, interactor, layer di interazione | 3.6 VR & interaction |
| Tipi di ScriptableObject e chi li consuma | 4 ScriptableObject |
| Resources, Addressables, bundle | 5 Asset loading |
| Un errore già pagato, con la sua causa | 7 Lessons |
| «X sta in `File.cs:riga`», senza spiegazione | 9 Quick-lookup |

Se una voce di lessons descrive come funziona un sistema, è nel posto sbagliato: spostala nel topic 3 e lascia in lessons solo la trappola.

## Update mirato

Cambiamento che un topic ✅ non riflette: nuova scena → topic 2 · nuovo Manager → topic 3 · nuovo tipo di SO → topic 4 · refactor → il topic toccato. Aggiorna **solo quel file**, più una riga in CHANGELOG e la data in INDEX. Non rigenerare la mappa. Una voce scritta a paragrafo che tocchi → riscrivila nello stile voce.

## Scene list a fine task (solo con `Scene: on`)

Rileggi la scene list del Build Settings (`GetBuildSettings` o `EditorBuildSettings.asset`) e confrontala con l'inventory del topic 2 e con le scene mappate nel 2.5.

- Scena build-enabled nuova → aggiungila all'inventory, porta il 2.5 a 🟡 in INDEX, riga in `STATUS.archive.md` §Grow, avvisa l'utente.
- Scena rimossa o disabilitata → marcala obsoleta nell'inventory e nel suo file 2.5.

Logga il delta in CHANGELOG. Costa poco: solo nomi ed enabled, le scene non si aprono.

## Auto-update a fine task

`Auto-update: a fine task` in INDEX → a lavoro completato fai Grow/Update e il re-check scene list come sopra, e aggiorna STATUS + "DA QUI" **senza chiedere conferma**: la sessione dopo riparte con «leggi INDEX e continua». Con `manuale` o `on commit`: solo su richiesta, su drift rilevato o su `PMAP COPERTURA`.

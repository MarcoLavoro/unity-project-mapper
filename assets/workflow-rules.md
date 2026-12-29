# Workflow rules — progetto Unity

> Regole di **come lavorare** (non di cosa documentare). Vanno nel `CLAUDE.md` del progetto target, NON nella skill.
> Copia il blocco sotto nel tuo `CLAUDE.md`, o chiedi a `unity-project-mapper-setup` di appenderlo (lo fa solo su richiesta). Se il `CLAUDE.md` ha già regole equivalenti, non duplicarle: tieni solo le sezioni che mancano.
> Due hanno un gemello deterministico negli hook (`preflight-play.ps1`, `housekeeping-check.ps1`): il preflight prima del Play e, solo se attivato con `-DraftsDir`, le bozze ferme da 48 h. Per le altre la prosa è tutto ciò che c'è; dove l'hook esiste, serve a far **leggere** l'avviso, non a sostituirlo.

---

## Preflight prima di ogni Play

Tre verifiche prima di dare per buono un risultato:

- **Progetto giusto** — l'istanza Unity aperta è quella della copia modificata. Fonte: ultima riga `WorkingDir:` di `Editor.log`, **letta dalla coda** (le prime occorrenze sono sessioni vecchie e danno la risposta opposta).
- **Compilazione finita** — nessun `.cs` più recente di `Library/ScriptAssemblies/Assembly-CSharp.dll`.
- **Scena giusta** — `Library/LastSceneManagerSetup.txt`.

Se uno dei tre non torna, il comportamento osservato **non è** una prova sul codice: si sistema l'ambiente, non il codice.

## Dump prima di toccare

Difetto visibile solo a runtime → il **primo** intervento è una fotografia dello stato (campi, layer, gerarchia, valori effettivi), a **zero modifiche**. Nessun parametro si cambia al primo giro.

Toccare prima di osservare trasforma una diagnosi in una serie di tentativi, e ogni tentativo costa un giro di Play.

## Fonti

- **Log**: `Editor.log`, filtrato per il prefisso di log del progetto e per la coda del file. La console MCP è **conferma, non prova**: quando è cieca restituisce vuoto, che non significa «nessun errore».
- **CHANGELOG**: mai `Read`, solo `Grep` sulla sigla della voce.
- **Mappa**: `pmap/INDEX.md` per orientarsi, non la cartella intera. Sui file già mappati, letture mirate con `offset`/`limit`, una volta sola.

## Documentazione interna prima delle persone

Prima di redigere una richiesta al team: ricerca testuale nella documentazione di progetto — se risponde, si chiude lì. Bozza non inviata entro 48 h → si rivaluta o si butta.

## Gate anti-correzione

Prima di **costruire** qualcosa non presente in una spec o in una richiesta esplicita (scene, script, prefab, bootstrapper, sistemi): fermati, descrivi cosa creeresti e perché, conferma. Spec ambigua → chiedi quale interpretazione vale, non sceglierne una e procedere. Eccezione: micro-modifiche ovvie e reversibili dentro un task già concordato.

Principio: **spec-grounded defaults** — il default è ciò che la documentazione dice, non ciò che sembra comodo.

## Stop-to-test

Quando un pezzo di lavoro diventa **testabile dall'utente**, fermati e faglielo provare, dicendo cosa testare e come (passi, scena, input attesi). Il feedback precoce costa meno della correzione di rotta tardiva.

---

*Separate dal mapping di proposito: l'architettura (mappa) è stabile, il workflow è trasversale a ogni task.*

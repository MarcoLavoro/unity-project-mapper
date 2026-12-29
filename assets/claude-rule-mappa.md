<!-- Template della regola "Mappa progetto" che unity-project-mapper appende al CLAUDE.md del progetto durante il Discovery (Step 1.f = Sì).
     Sostituzioni prima di scrivere:
       {{N}}     = (massimo numero tra gli heading "## <n>. …" del CLAUDE.md) + 1. Se il file non usa numeri, togli "{{N}}. ".
       {{PMAP}}  = percorso della cartella mappa secondo la location scelta in 1.b:  pmap  (Root)  |  .claude/pmap  (locale).
     L'heading "## {{N}}. Mappa progetto" fa da sentinella per l'idempotenza: niente marker aggiuntivi. -->

## {{N}}. Mappa progetto

Mappa in cartella `{{PMAP}}/`. Entry-point: `{{PMAP}}/INDEX.md` — leggerlo **all'avvio** (skill `unity-project-mapper`): dà routing + copertura ✅/🟡/⬜ dei topic. Da lì aprire solo i file di topic che il task tocca.

- Architettura → `{{PMAP}}/map/N-topic.md` (un file per topic, mai un MAP unico).
- Task corrente → `{{PMAP}}/STATUS.md`. Backlog/idee/chiusi → `{{PMAP}}/STATUS.archive.md` (solo Grep). Storia → `{{PMAP}}/CHANGELOG.md` (solo Grep).
- Stile: `File.cs:riga` + una riga di sintesi, niente paragrafi. Soglie in caratteri.

A fine task: ciò che hai capito del progetto va nel file del topic **strutturale** che riguarda (architettura, entry point, modelli…), non in lessons/quick-lookup, che tengono solo trappole pagate e puntatori. Poi marcatore e data in `INDEX.md`, una riga in `CHANGELOG.md`. Avviso `PMAP COPERTURA` = topic rimasti indietro: se il task ne ha toccato uno, completalo subito.

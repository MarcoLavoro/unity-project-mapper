<!-- Template of the "Project map" rule that unity-project-mapper-setup appends to the project's CLAUDE.md during Discovery (Step 1.f = Yes).
     Two versions, same content: copy ONLY the one in the language of that CLAUDE.md (new file or other language → English), without the "=== … ===" line.
     Replacements before writing:
       {{N}}     = (highest number among the "## <n>. …" headings of the CLAUDE.md) + 1. If the file does not use numbers, drop "{{N}}. ".
       {{PMAP}}  = path of the map folder for the location chosen in 1.b:  pmap  (Root)  |  .claude/pmap  (local).
     The heading is the idempotency sentinel, no extra marker: if either "Project map" or "Mappa progetto" is already there, do not append anything. -->

=== English ===

## {{N}}. Project map

The map is in the `{{PMAP}}/` folder. Entry point: `{{PMAP}}/INDEX.md` — read it **at start** (skill `unity-project-mapper`): it gives routing + coverage ✅/🟡/⬜ of the topics. From there open only the topic files the task touches.

- Architecture → `{{PMAP}}/map/N-topic.md` (one file per topic, never a single MAP).
- Current task → `{{PMAP}}/STATUS.md`. Backlog/ideas/closed → `{{PMAP}}/STATUS.archive.md` (Grep only). History → `{{PMAP}}/CHANGELOG.md` (Grep only).
- Style: `File.cs:line` + one line of summary, no paragraphs. Limits in characters.

At the end of a task: what you understood about the project goes into the file of the **structural** topic it concerns (architecture, entry points, models…), not into lessons/quick-lookup, which hold only traps already paid for and pointers. Then marker and date in `INDEX.md`, one row in `CHANGELOG.md`. `PMAP COVERAGE` warning = topics left behind: if the task touched one, complete it right away.

=== Italiano ===

## {{N}}. Mappa progetto" fa da sentinella per l'idempotenza: niente marker aggiuntivi. -->

## {{N}}. Mappa progetto

Mappa in cartella `{{PMAP}}/`. Entry-point: `{{PMAP}}/INDEX.md` — leggerlo **all'avvio** (skill `unity-project-mapper`): dà routing + copertura ✅/🟡/⬜ dei topic. Da lì aprire solo i file di topic che il task tocca.

- Architettura → `{{PMAP}}/map/N-topic.md` (un file per topic, mai un MAP unico).
- Task corrente → `{{PMAP}}/STATUS.md`. Backlog/idee/chiusi → `{{PMAP}}/STATUS.archive.md` (solo Grep). Storia → `{{PMAP}}/CHANGELOG.md` (solo Grep).
- Stile: `File.cs:riga` + una riga di sintesi, niente paragrafi. Soglie in caratteri.

A fine task: ciò che hai capito del progetto va nel file del topic **strutturale** che riguarda (architettura, entry point, modelli…), non in lessons/quick-lookup, che tengono solo trappole pagate e puntatori. Poi marcatore e data in `INDEX.md`, una riga in `CHANGELOG.md`. Avviso `PMAP COVERAGE` = topic rimasti indietro: se il task ne ha toccato uno, completalo subito.

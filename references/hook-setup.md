# Hook di guardia pmap — installazione e portabilità

Serve al setup e alla riconfigurazione (`unity-project-mapper-setup`), non alla manutenzione quotidiana. Chi usa la mappa non ha bisogno di leggerlo: gli avvisi `PMAP …` dicono già cosa aprire.

## Cosa c'è e dove vive la logica

| File (in `assets/`) | Cosa è |
|---|---|
| `housekeeping-check.ps1` | Lo script di guardia per Windows (PowerShell 5.1). Soglie e testi degli avvisi stanno qui: un posto solo. |
| `housekeeping-check.sh` | Lo stesso script per macOS, Linux e Git Bash: stesse soglie, stessi avvisi. Sono due file per non obbligare a installare PowerShell fuori da Windows; chi cambia una soglia la cambia in entrambi. |
| `pmap-guard-hook.json` | Il blocco `hooks` da copiare nel `settings.local.json` del progetto. Non contiene logica. |

Lo script ha due modi, e non blocca mai (esce sempre 0, scrive solo un avviso in contesto):

| Modo | Evento | Guarda | Avvisi |
|---|---|---|---|
| default | `SessionStart` | tutta `pmap/` | `PMAP GONFIO`, `PMAP INDICE`, `PMAP VECCHIO` |
| `-TouchedFile` | `PostToolUse` su `Edit`/`Write` | solo il file appena scritto | `PMAP SFORATO`, `PMAP COPERTURA` |

`pmap/` lo trova da solo in `<root>/.claude/pmap`, `<root>/.opencode/pmap` e `<root>/pmap` (se ce n'è più d'una: quella con l'`INDEX.md` più recente).

## Consenso: una regola sola

L'hook modifica `.claude/settings.local.json` del progetto e fa girare uno script a ogni sessione: serve un sì esplicito dell'utente, chiesto **una volta**.

- **Hook assente** (primo setup, o §F di `reconfigure-protocol.md`): chiedi, spiegando in una riga cosa fa. No → non insistere e non richiederlo; scrivi nel report come attivarlo dopo.
- **Hook già presente** (anche con path rotto o `<PATH>` mai sostituito): il consenso c'è già stato. Riparalo senza chiedere e dillo nel report.
- **Sessione non interattiva** (`-p`, subagent, background): non installare nulla. Riparare un blocco esistente è ammesso.

## Installazione

1. **Trova la cartella `assets/` vera.** È quella accanto a questa `references/`: usa il percorso reale da cui hai letto questo file. Non darla per scontata in `<ProjectRoot>/.claude/skills/`: la skill può essere installata nella home dell'utente o da un plugin.
2. **Copia il blocco `hooks`** di `assets/pmap-guard-hook.json` in `<ProjectRoot>/.claude/settings.local.json` (non in `settings.json`: i percorsi assoluti sono della macchina e non si committano). Il file esiste già → aggiungi ogni elemento in coda agli array `SessionStart` e `PostToolUse`, senza toccare quello che c'è. `_comment` non si copia.
3. **Sostituisci i segnaposto**:
   - `<PATH>` → percorso assoluto di `assets/`, con le barre `/` anche su Windows (`C:/Users/me/.claude/skills/unity-project-mapper/assets`). Il comando passa da una shell: le `\` andrebbero raddoppiate nel JSON e si rompono facilmente.
   - `<PMAP>` → percorso assoluto di `pmap/` in forma POSIX senza la barra iniziale: `C:\Progetti\App\pmap` → `Edit(//c/Progetti/App/pmap/**)`; `/home/me/app/pmap` → `Edit(//home/me/app/pmap/**)`. Non usare `**/pmap/**`: si risolve dalla cartella corrente e, se la sessione parte da una sottocartella, l'hook tace.
4. **Verifica**: il JSON si carica (`python -m json.tool .claude/settings.local.json`) e il comando, lanciato a mano dalla root del progetto, esce 0 con output vuoto oppure una riga JSON che contiene `PMAP …`.
5. `SessionStart` vale dalla sessione successiva; `PostToolUse` di norma subito.

I due handler `PostToolUse` sono voluti: il campo `if` accetta una sola regola, e serve a non lanciare lo script per ogni file scritto fuori da `pmap/`.

## macOS e Linux

Stesso blocco, cambia solo il comando:

```json
"command": "bash \"<PATH>/housekeeping-check.sh\""
"command": "bash \"<PATH>/housekeeping-check.sh\" --touched-file"
```

Lo script usa solo strumenti di base (`awk`, `sed`, `tr`, `wc`, `find`, `sort`, `grep`); se c'è `jq` lo usa per leggere il JSON dell'hook, altrimenti fa da sé.

Stato delle prove (dicembre 2026), detto com'è:
- `housekeeping-check.sh` è stato provato con Git Bash su Windows, sugli stessi casi del `.ps1` e con gli stessi risultati. **Non** è stato provato su un macOS o un Linux veri: è scritto evitando le opzioni solo-GNU e le novità di bash 4, ma la prima installazione su quei sistemi va verificata col passo 4.
- `housekeeping-check.ps1` è stato provato con Windows PowerShell 5.1. Con PowerShell 7 (`pwsh -NoProfile -File …`) non è stato provato.
- Senza `jq`, un percorso che l'hook riceve con caratteri in forma `\uXXXX` non viene riconosciuto e `--touched-file` tace per quel file.

## Opzioni

- **Non ripetere l'avviso dopo una compattazione**: aggiungi `"matcher": "startup|resume|clear"` accanto a `"hooks"` nell'elemento `SessionStart`. Senza `matcher` l'hook parte per ogni origine (`startup`, `resume`, `clear`, `compact`, `fork`).
- **Bozze ferme** (spento se non lo chiedi): se il progetto ha una cartella di bozze da inviare (richieste al team, mail, ticket), aggiungi al comando di `SessionStart` `-DraftsDir "<cartella relativa alla root>"` (bash: `--drafts-dir`). All'avvio segnala `BOZZE FERME` per i file fermi da più di 48 ore; `-DraftsMaxHours <ore>` (bash: `--drafts-max-hours`) cambia il limite.
- **Skill installata dentro il progetto** (`.claude/skills/`): la documentazione di Claude Code descrive una forma senza percorso assoluto, `"command": "powershell.exe"` con `"args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "${CLAUDE_PROJECT_DIR}/.claude/skills/unity-project-mapper/assets/housekeeping-check.ps1"]`. Vale solo in quel caso e non l'abbiamo provata in una sessione reale (da verificare, dic 2026): il default resta `<PATH>`.

## Limiti

- L'hook vede le scritture fatte con `Edit` e `Write`. Un file di `pmap/` scritto dalla shell non viene controllato: per questo la skill chiede di scrivere la mappa con gli strumenti di modifica.
- Non blocca mai: se lo script fallisce, la sessione va avanti senza avviso. Resta la regola della skill (chi scrive, pota).
- I caratteri si contano come unità UTF-16 (come fa PowerShell). Le soglie sono larghe: uno scarto di pochi caratteri tra i due script non cambia il comportamento.

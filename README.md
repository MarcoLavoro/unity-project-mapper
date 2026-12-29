<p align="center"><img src=".github/banner.svg" alt="unity-project-mapper: Usa e aggiorna la mappa di un progetto Unity" width="100%"></p>

# unity-project-mapper

**Claude sa già dove sono scene, manager, prefab e ScriptableObject.** Legge una mappa breve del progetto Unity, apre solo la parte che gli serve e la aggiorna mentre lavora.

> **In English:** keeps a small, indexed architecture map (`pmap/`) of a Unity project (scenes, managers, prefabs, ScriptableObjects, Inspector wiring) so Claude Code does not re-explore it every session. The skill is written in Italian.

> [!IMPORTANT]
> Questa skill **usa** la mappa. Per **crearla** serve anche [`unity-project-mapper-setup`](https://github.com/MarcoLavoro/unity-project-mapper-setup): installale insieme. Per progetti non Unity c'è [`project-mapper`](https://github.com/MarcoLavoro/project-mapper).

## Perché Unity ha una skill sua

In Unity metà dell'architettura non è nel codice: sta nelle scene, nei prefab e nei campi collegati dall'Inspector. Leggere quei file a ogni sessione costa molto. La mappa tiene il risultato in poche righe:

```text
Scena › Oggetto › Componente.campo
```

## Come funziona

```mermaid
flowchart LR
    A[Nuova sessione] --> B[INDEX.md]
    B --> C[Solo il topic che serve]
    C --> D[Lavoro su codice e scene]
    D --> E{Zona non mappata?}
    E -- sì --> F[Aggiunge quel topic]
    F --> B
```

- **Un file per argomento.** Una scena critica o un sistema importante può averne uno suo.
- **Copertura dichiarata.** ✅ esplorato, 🟡 in parte, ⬜ non ancora mappato (che non vuol dire «non esiste»).
- **File corti.** Ogni file ha un tetto in caratteri. Un controllo facoltativo avvisa quando viene superato, e non blocca mai.

## In più per Unity

| Funzione | Cosa fa |
|---|---|
| Voci `🎮[RUNTIME]` | Segnalano ciò che si vede solo in Play: Claude prima fotografa lo stato, poi modifica |
| Controllo prima del Play | Avvisa se l'Editor ha aperto un'altra copia del progetto, se gli script non sono stati ricompilati o se la scena non è quella attesa |
| Lettura dall'Editor | Se hai un server MCP di Unity collegato, scene e collegamenti si leggono da lì e non dai file YAML |

Sono tutte facoltative.

## Installazione

Servono tutte e due le skill, una accanto all'altra. I comandi sono gli stessi su Windows (PowerShell), macOS e Linux:

```bash
git clone https://github.com/MarcoLavoro/unity-project-mapper "$HOME/.claude/skills/unity-project-mapper"
git clone https://github.com/MarcoLavoro/unity-project-mapper-setup "$HOME/.claude/skills/unity-project-mapper-setup"
```

Poi apri una sessione nuova di Claude Code. Per averla in un solo progetto, usa `.claude/skills/` dentro il progetto al posto di `$HOME/.claude/skills/`.

Per aggiornarla: `git -C "$HOME/.claude/skills/unity-project-mapper" pull`. Il nome della cartella deve restare `unity-project-mapper`.

## Come si usa

Dopo aver creato la mappa con `unity-project-mapper-setup`:

- «leggi INDEX e continua»
- «questa area non è mappata»
- «aggiorna la mappa»
- «prepara la consegna»: a fine sessione scrive cosa è fatto, cosa manca e da dove ripartire

## Cosa c'è dentro

| Cartella | Contenuto |
|---|---|
| [`SKILL.md`](SKILL.md) | Le regole e la tabella «cosa fare, cosa aprire» |
| [`references/`](references) | Come esplorare un progetto Unity, far crescere e potare la mappa, usare MCP |
| [`assets/`](assets) | I modelli dei file, il controllo delle dimensioni e quello prima del Play |

## Requisiti e limiti

- La skill non ha dipendenze. Il controllo delle dimensioni richiede Windows PowerShell 5.1 oppure bash, quello prima del Play solo PowerShell.
- Il server MCP incluso nell'Editor (`com.unity.ai.assistant`) è stato deprecato da Unity a favore del suo CLI. La skill funziona anche senza MCP.
- Il controllo prima del Play legge file interni di Unity non documentati: se cambiano formato, tace.
- Questa versione non è ancora stata provata con un Editor reale, né su macOS e Linux.

## Le altre skill

| Skill | Cosa fa |
|---|---|
| [`cleanup-discipline`](https://github.com/MarcoLavoro/cleanup-discipline) | Pulizia di fine lavoro e controllo dei segreti nei commit |
| [`precision`](https://github.com/MarcoLavoro/precision) | Una fonte per ogni dato, niente «funziona» senza averlo eseguito |
| [`project-mapper`](https://github.com/MarcoLavoro/project-mapper) | Usa e aggiorna la mappa di un progetto |
| [`project-mapper-setup`](https://github.com/MarcoLavoro/project-mapper-setup) | Crea la mappa di un progetto |
| [`unity-project-mapper-setup`](https://github.com/MarcoLavoro/unity-project-mapper-setup) | Crea la mappa di un progetto Unity |
| [`doc-distiller`](https://github.com/MarcoLavoro/doc-distiller) | Da PDF, Word, Excel e immagini a specifiche con le fonti |
| [`workflow-audit`](https://github.com/MarcoLavoro/workflow-audit) | Misura dove finiscono i token nelle sessioni |
| [`workflow-principles`](https://github.com/MarcoLavoro/workflow-principles) | Dodici regole per impostare il lavoro |

## Licenza

Copyright (c) 2026 MarcoLavoro. [PolyForm Strict 1.0.0](LICENSE.md): puoi usare la skill per scopi non commerciali. Non puoi ridistribuirla, modificarla né crearne opere derivate.

Progetto indipendente, non affiliato a Unity Technologies. «Unity» è un marchio dei rispettivi titolari.

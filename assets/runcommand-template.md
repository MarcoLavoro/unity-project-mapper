# `Unity_RunCommand` — forma canonica

> Forma di partenza per ogni `Unity_RunCommand`, il tool che compila ed esegue C# dentro l'editor (quale server MCP lo offre → `references/mcp-extraction.md` §Quale server MCP). Non è una raccolta di consigli: ognuno di questi divieti è stato pagato con un `UNEXPECTED_ERROR` o una `NullReferenceException` e poi **riscoperto** invece che applicato. Il problema non è la fragilità dello strumento, che è nota — è che il workaround non parte come default.

## Template

```csharp
using UnityEngine;
using UnityEditor;
// Alias obbligatori: senza, "Image" collide fra UnityEngine.UI e UnityEngine.UIElements.
// Le direttive using stanno QUI, prima della classe: dentro il corpo di una classe non compilano.
using UIImage = UnityEngine.UI.Image;
using UIMask = UnityEngine.UI.Mask;
using UIRectMask2D = UnityEngine.UI.RectMask2D;

internal class CommandScript : IRunCommand
{
    public void Execute(ExecutionResult result)
    {
        // Concatenazione, non format args (vedi divieto 2).
        result.Log("[cmd] avvio");

        var go = GameObject.Find("NomeEsatto");
        if (go == null) { result.Log("[cmd] non trovato: NomeEsatto"); return; }

        result.Log("[cmd] fatto: " + go.name);
    }
}
```

Vincoli di forma, dalla documentazione Unity del tool: la classe si chiama **`CommandScript`** (un altro nome → `NullReferenceException`), è **`internal`** (`public` → errore «Inconsistent Accessibility»), implementa `IRunCommand`, e `Execute` riceve un `ExecutionResult`. Niente istruzioni fuori dalla classe.

Se il comando **modifica** la scena (per mappare basta leggere): `result.RegisterObjectCreation(obj)` dopo una creazione, `result.RegisterObjectModification(obj)` **prima** di cambiare una proprietà, `result.DestroyObject(obj)` al posto di `Object.DestroyImmediate`. È ciò che rende l'operazione annullabile con Undo.

## Divieti

1. **Niente `System.Reflection`** (`BindingFlags`, `GetField`, `GetProperty`) → `NullReferenceException`.
   Al suo posto: `SerializedObject` + `FindProperty`.

2. **Niente format args in `result.Log`**: `result.Log("...{0}...", arg)` ha fatto crashare il bridge.
   Al suo posto: concatenazione (`result.Log("x = " + x)`). La documentazione Unity presenta i segnaposto `{0}` come uso previsto: su una versione che li regge non sono un errore, ma la concatenazione funziona ovunque, quindi resta il default.

3. **Alias UI obbligatori** — `UIImage`, `UIMask`, `UIRectMask2D`: la collisione di namespace su `Image` è silenziosa in scrittura e fatale in compilazione.

4. **`GameObject.Find` per raggiungere un oggetto noto per nome**, non una ricerca per tipo. `FindObjectOfType` è obsoleto, e nelle versioni recenti di Unity 6 è deprecato anche `FindFirstObjectByType`: se serve davvero cercare per tipo, `FindAnyObjectByType`.

5. **Non aggiornare `com.unity.ai.assistant` a metà lavoro.** Un aggiornamento del package ha già rotto il bridge in questo flusso, e Unity ha deprecato il server MCP in-Editor di quel package a favore del Unity CLI: cambiare versione o migrare è una decisione dell'utente, da prendere a task chiuso, non l'effetto collaterale di un fix. La versione su cui il progetto funziona si annota nel topic 1 (`map/1-metadata.md`).

## Se fallisce

Il bridge **cade sul domain reload** (dopo una compilazione, un cambio di Play Mode, un import). Un fallimento subito dopo una modifica di codice non è una prova che il comando sia sbagliato: **attendi la fine della compilazione e ritenta una volta**. Se fallisce anche al secondo giro, allora è il comando.

Se l'errore di compilazione dice che `IRunCommand` o `ExecutionResult` non esistono, la versione installata del server usa un contratto diverso da questo: leggi la descrizione del tool nella sessione e adegua il template, non indovinare.

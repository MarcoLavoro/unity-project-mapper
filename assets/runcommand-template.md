# `Unity_RunCommand` — canonical form

> Starting form for every `Unity_RunCommand`, the tool that compiles and runs C# inside the editor (which MCP server offers it → `references/mcp-extraction.md` §Which Unity MCP server). It is not a collection of tips: each of these prohibitions was paid for with an `UNEXPECTED_ERROR` or a `NullReferenceException` and then **rediscovered** instead of applied. The problem is not that the tool is fragile, which is known — it is that the workaround does not start as the default.

## Template

```csharp
using UnityEngine;
using UnityEditor;
// Mandatory aliases: without them "Image" collides between UnityEngine.UI and UnityEngine.UIElements.
// The using directives go HERE, before the class: inside a class body they do not compile.
using UIImage = UnityEngine.UI.Image;
using UIMask = UnityEngine.UI.Mask;
using UIRectMask2D = UnityEngine.UI.RectMask2D;

internal class CommandScript : IRunCommand
{
    public void Execute(ExecutionResult result)
    {
        // Concatenation, not format args (see prohibition 2).
        result.Log("[cmd] start");

        var go = GameObject.Find("ExactName");
        if (go == null) { result.Log("[cmd] not found: ExactName"); return; }

        result.Log("[cmd] done: " + go.name);
    }
}
```

Form constraints, from Unity's documentation of the tool: the class is called **`CommandScript`** (another name → `NullReferenceException`), it is **`internal`** (`public` → "Inconsistent Accessibility" error), it implements `IRunCommand`, and `Execute` receives an `ExecutionResult`. No statements outside the class.

If the command **modifies** the scene (reading is enough for mapping): `result.RegisterObjectCreation(obj)` after a creation, `result.RegisterObjectModification(obj)` **before** changing a property, `result.DestroyObject(obj)` instead of `Object.DestroyImmediate`. That is what makes the operation reversible with Undo.

## Prohibitions

1. **No `System.Reflection`** (`BindingFlags`, `GetField`, `GetProperty`) → `NullReferenceException`.
   Instead: `SerializedObject` + `FindProperty`.

2. **No format args in `result.Log`**: `result.Log("...{0}...", arg)` has crashed the bridge.
   Instead: concatenation (`result.Log("x = " + x)`). Unity's documentation presents the `{0}` placeholders as intended use: on a version that supports them they are not an error, but concatenation works everywhere, so it stays the default.

3. **UI aliases are mandatory** — `UIImage`, `UIMask`, `UIRectMask2D`: the namespace collision on `Image` is silent while writing and fatal when compiling.

4. **`GameObject.Find` to reach an object known by name**, not a search by type. `FindObjectOfType` is obsolete, and in recent Unity 6 versions `FindFirstObjectByType` is deprecated too: if you really need to search by type, `FindAnyObjectByType`.

5. **Do not update `com.unity.ai.assistant` halfway through the work.** A package update has already broken the bridge in this workflow, and Unity has deprecated that package's in-Editor MCP server in favour of the Unity CLI: changing version or migrating is the user's decision, to be taken once the task is closed, not the side effect of a fix. The version the project works on is noted in topic 1 (`map/1-metadata.md`).

## If it fails

The bridge **drops on domain reload** (after a compilation, a Play Mode change, an import). A failure right after a code change is not evidence that the command is wrong: **wait for the compilation to finish and retry once**. If it fails the second time too, then it is the command.

If the compile error says that `IRunCommand` or `ExecutionResult` do not exist, the installed server version uses a different contract from this one: read the tool description in the session and adapt the template, do not guess.

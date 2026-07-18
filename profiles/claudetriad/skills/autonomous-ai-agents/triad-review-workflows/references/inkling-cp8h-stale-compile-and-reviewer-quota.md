# Inkling CP8h: stale Unity compile errors, project-pinned relay probes, and no-verdict reviewer lanes

Session lesson from Inkling CP8h gentle Steam condensation.

## Stale Unity compiler errors after agent edits

A user reported:

```text
Assets\_Project\Tests\EditMode\ThermalRuleBakerTests.cs(68,10): error CS0579: Duplicate 'Test' attribute
```

The live disk file no longer had a duplicate `[Test]`; the reported coordinate corresponded to a prior file layout. The correct recovery pattern was:

1. Read the exact source region on disk and inspect the current attribute stack around the method.
2. Ask the writer lane for a narrow compile-fix checkpoint rather than broad edits.
3. If disk is clean, treat the Unity error as potentially stale until a project-pinned Unity compile probe proves otherwise.
4. Trigger a fresh compile/probe through the **Inkling-pinned relay path** (`relay_win.exe --mcp --project-path E:/GitHub/Magi-AGI/Inkling/Inkling/Assets`) and verify:
   - `Application.dataPath` is the intended project;
   - `EditorUtility.scriptCompilationFailed == false`;
   - console/log scan no longer contains the reported error code/message.
5. Only report closure after the pinned project probe compiles; if the error persists after a fresh compile, ask for the new coordinates because Unity may be reading a different file/state.

## Do not trust the wrong Unity MCP project

In this session, the direct native MCP tool was pinned to `LedgeBoardGame`, not Inkling. Its compile success was irrelevant. When a Unity control room has multiple editor relays/tools available, every compile/runtime probe must log `Application.dataPath` and active scene; discard results from the wrong project and rerun through the exact relay path for the target project.

## Reviewer lane outcome semantics

Codex returned `approve_with_notes` with no blockers. The Gemini/agy lane hit subscription quota and returned no `TRIAD_REVIEW`. Record that as `no_verdict`, not approval. Present/record the user choices: waive for this checkpoint, wait for reset, use a substitute reviewer, or continue uncommitted/playtest-only.

## Useful reviewer notes from CP8h

- Exact-value tests (`water ~= 0.15`, `steam ~= 0.85`) are stronger than `water > 0` when the bug class is accidental full-rate condensation.
- If scene YAML omits a newly added serialized field such as `freezeHeatCost`, runtime may still use the code default, but the scene is not self-describing and can drift if defaults change. Treat this as nonblocking unless the checkpoint's goal is to pin all playtest knobs in scene YAML.

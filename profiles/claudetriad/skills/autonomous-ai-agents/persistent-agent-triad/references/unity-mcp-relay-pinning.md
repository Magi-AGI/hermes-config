# Unity MCP relay pinning and verification in triad workflows

Use this when a triad workstream involves Unity and Claude Code must talk to one of multiple open Unity editors through Unity's relay MCP server.

## Durable lessons

- The Unity relay `--project-path` match is literal. In observed Unity AI relay `1.0.12-build.91`, the editor registers `project_path` as `Application.dataPath`, not the Unity project root. That means forward slashes and a trailing `/Assets`, e.g. `E:/GitHub/Magi-AGI/Inkling/Inkling/Assets`.
- If `--project-path` is missing or mismatched, the relay may connect to the wrong/first discovered Unity instance or connect with zero useful tools. A green/connected-looking MCP entry is not enough for triad acceptance.
- Discovery files under `~/.unity/mcp/connections/bridge-*.json` contain the authoritative live `project_path`, `editor_pid`, named pipe path, and protocol version. Read those first when pinning multiple editors.
- Project-local legacy MCP servers can shadow or confuse the picture. Check `claude mcp list` from the target workdir and `claude mcp get <name>`; remove/ignore stale local entries only after confirming scope.

## Verification sequence before continuing Unity work

1. Configure one MCP server per Unity editor, with exact `--project-path <dataPath>` values from the bridge JSON files.
2. Reconnect/list MCP servers from the target project workdir.
3. Do a real tool discovery check: `tools/list` should expose Unity tools such as `Unity_RunCommand` and `Unity_GetConsoleLogs`; do not stop at “connected”.
4. Run a small `Unity_RunCommand` identity probe and require at least:
   - `Application.productName`
   - `PlayerSettings.productName`
   - `Application.dataPath`
   - active scene path
5. Run `Unity_GetConsoleLogs` for errors/exceptions before claiming compile health.
6. Only then continue Claude writer packets, reviewer packets, or ask the user for subjective playtesting.

## Minimal C# identity probe for `Unity_RunCommand`

```csharp
using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;

internal class CommandScript : IRunCommand
{
    public void Execute(ExecutionResult result)
    {
        result.Log("Application.productName=" + Application.productName);
        result.Log("PlayerSettings.productName=" + PlayerSettings.productName);
        result.Log("Application.dataPath=" + Application.dataPath);
        result.Log("ActiveScene.path=" + EditorSceneManager.GetActiveScene().path);
        result.Log("UnityVersion=" + Application.unityVersion);
    }
}
```

## Pitfalls

- Some relay/debug tools such as `_server_info` may appear in list output but fail in production mode. Prefer normal Unity tools for verification.
- `Unity_RunCommand` can report generic `UNEXPECTED_ERROR: Object reference not set to an instance of an object` for certain reflection-heavy snippets even when simpler compile probes work. Keep smoke probes minimal and use typed references/imports when possible.
- For asset-backed setting checks, compile a typed command and load the asset with `AssetDatabase.LoadAssetAtPath<T>()`; this verifies both script compilation and serialized value loading.

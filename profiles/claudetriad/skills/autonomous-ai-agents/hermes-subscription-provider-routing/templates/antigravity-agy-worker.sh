#!/usr/bin/env bash
set -euo pipefail

# Antigravity (agy) OAuth worker for Hermes — current Gemini reviewer lane transport.
# Uses the local Antigravity CLI OAuth/keyring account, not GOOGLE_API_KEY/GEMINI_API_KEY.
# Verified against agy 1.1.1 (C:/Users/<user>/AppData/Local/agy/bin/agy).
#
# Usage:
#   antigravity-agy-worker.sh [workdir] 'task text'
#   printf 'task' | antigravity-agy-worker.sh [workdir]
#
# stdin is supported here, but this script writes stdin to a temp packet file and
# passes agy a *file path*. Piping a packet straight into agy's stdin does not work:
# `agy -p '...' < packet.md` returned status ERROR / "timeout waiting for response".
#
# Read-only by default: --mode plan --sandbox. Do not add --dangerously-skip-permissions
# to the defaults; the reviewer lane is read-only unless the user explicitly widens it.
#
# Optional env:
#   AGY_CONVERSATION   conversation_id to resume (from a prior run's JSON output)
#   AGY_MODEL          model override
#   AGY_PROJECT        project override
#   AGY_PRINT_TIMEOUT  print timeout (default 5m0s)
#   AGY_EXTRA_ADD_DIRS semicolon- or newline-separated extra dirs, each passed as --add-dir
#                       Do not use colon: Windows drive paths contain ':'.
#
# ---------------------------------------------------------------------------
# HISTORICAL — deprecated Gemini CLI invocation this worker replaces.
# Kept verbatim for rollback/history. The `gemini` CLI path is dead for this
# profile; see templates/gemini-ultra-worker.sh for the full old wrapper.
#
# Historical/deprecated Gemini CLI invocation preserved verbatim:
#   export GEMINI_CLI_TRUST_WORKSPACE=true
#   exec gemini \
#     --skip-trust \
#     --allowed-mcp-server-names "$GEMINI_ALLOWED_MCP" \
#     --output-format text \
#     --prompt "$PROMPT"
#
# agy has no --skip-trust and no --allowed-mcp-server-names equivalent. Workspace
# trust is handled by --mode plan --sandbox plus an explicit workdir; there is no
# MCP allowlist, so keep packets self-contained rather than MCP-dependent.
# ---------------------------------------------------------------------------

WORKDIR="${1:-$PWD}"
if [[ $# -gt 0 ]]; then shift || true; fi

if [[ ! -d "$WORKDIR" ]]; then
  echo "antigravity-agy-worker: workdir does not exist: $WORKDIR" >&2
  exit 2
fi

PROMPT="${*:-}"

# Temp packet file, only created when reading stdin. Keep it under WORKDIR
# rather than MSYS /tmp: agy can read /tmp packets but may report status ERROR
# with invalid-tool-call metadata. Workdir/C:/... packet paths return SUCCESS.
PACKET=""
PACKET_DIR=""
cleanup() {
  if [[ -n "$PACKET" && -f "$PACKET" ]]; then rm -f "$PACKET"; fi
  if [[ -n "$PACKET_DIR" && -d "$PACKET_DIR" ]]; then rmdir "$PACKET_DIR" 2>/dev/null || true; fi
}
trap cleanup EXIT

if [[ -z "$PROMPT" ]]; then
  PACKET_DIR="$WORKDIR/.agy-packet-tmp"
  mkdir -p "$PACKET_DIR"
  PACKET="$(mktemp "$PACKET_DIR/agy-packet-XXXXXX.md")"
  cat > "$PACKET"
  if [[ ! -s "$PACKET" ]]; then
    echo "antigravity-agy-worker: prompt required via stdin or args" >&2
    exit 2
  fi
  PROMPT="Read this packet file and follow its instructions exactly: $PACKET"
fi

cd "$WORKDIR"

# Force subscription/OAuth path and avoid accidentally using metered API keys
# inherited from Hermes/.env. Leave ANTIGRAVITY_TOKEN / keyring OAuth intact:
# those are the headless subscription auth routes.
unset GOOGLE_API_KEY GEMINI_API_KEY GOOGLE_GENAI_API_KEY
export NO_COLOR=1

AGY_PRINT_TIMEOUT="${AGY_PRINT_TIMEOUT:-5m0s}"

args=(
  -p "$PROMPT"
  --mode plan
  --sandbox
  --output-format json
  --print-timeout "$AGY_PRINT_TIMEOUT"
)

# Resume a persistent reviewer conversation. agy has no list-sessions equivalent:
# if the ID is lost or rejected, fall back to a fresh fully self-embedded packet
# and record the loss explicitly rather than silently starting a new lane.
if [[ -n "${AGY_CONVERSATION:-}" ]]; then
  args+=(--conversation "$AGY_CONVERSATION")
fi
if [[ -n "${AGY_MODEL:-}" ]]; then
  args+=(--model "$AGY_MODEL")
fi
if [[ -n "${AGY_PROJECT:-}" ]]; then
  args+=(--project "$AGY_PROJECT")
fi

# Temp stdin packets are created under WORKDIR for Windows/agy path stability, so
# they do not need a separate --add-dir. External state/checkpoint dirs can still
# be granted below via AGY_EXTRA_ADD_DIRS.

# Grant read access to packet/state dirs outside the workdir, e.g. triad state.
# Use semicolon/newline separators instead of colon because Windows paths like
# C:/Users/... contain ':' and must remain intact.
if [[ -n "${AGY_EXTRA_ADD_DIRS:-}" ]]; then
  while IFS= read -r dir; do
    [[ -n "$dir" ]] && args+=(--add-dir "$dir")
  done < <(printf '%s\n' "$AGY_EXTRA_ADD_DIRS" | tr ';' '\n')
fi

# Not exec: the EXIT trap must still run to remove the temp packet file.
agy "${args[@]}"

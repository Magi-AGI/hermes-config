#!/usr/bin/env bash
# Re-copy the live Hermes config.yaml files into this repo and re-redact secrets.
# Safe to re-run; never modifies the live originals. Run from anywhere.
set -euo pipefail

SRC="${HERMES_HOME:-$HOME/AppData/Local/hermes}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ ! -f "$SRC/config.yaml" ]; then
  echo "error: no config.yaml under HERMES_HOME=$SRC" >&2
  exit 1
fi

echo "Copying config.yaml files from $SRC ..."
cp "$SRC/config.yaml" "$REPO/config.yaml"
for p in "$SRC"/profiles/*/; do
  name="$(basename "$p")"
  [ -f "$p/config.yaml" ] || continue
  mkdir -p "$REPO/profiles/$name"
  cp "$p/config.yaml" "$REPO/profiles/$name/config.yaml"
done

echo "Redacting credentials ..."
find "$REPO" -name config.yaml -exec sed -i -E 's/(MCP_PASSWORD:[[:space:]]*)\S.*/\1${MCP_PASSWORD}/' {} +
find "$REPO" -name config.yaml -exec sed -i -E "s/((^|[[:space:]])(password|passwd|token|secret|api_key|apikey|access_key|client_secret)[[:space:]]*:[[:space:]]*)(['\"]?)[^'\"[:space:]#][^#]*/\1\4\${REDACTED}/I" {} +
find "$REPO" -name config.yaml -exec sed -i -E 's/(sk-[A-Za-z0-9_-]{6,}|eyJ[A-Za-z0-9._-]{10,}|gh[pousr]_[A-Za-z0-9]{10,}|AKIA[A-Z0-9]{10,}|AQ\.[A-Za-z0-9_-]{10,})/<REDACTED>/g' {} +

echo "Verifying no secrets survived ..."
leak="$(grep -rinE "magi-agi4President|sk-[A-Za-z0-9]|eyJ[A-Za-z0-9]|gh[pousr]_[A-Za-z0-9]|AKIA[A-Z0-9]|AQ\.[A-Za-z0-9]|(password|passwd|token|secret|api_key|apikey|access_key|client_secret)[[:space:]]*:[[:space:]]*['\"]?[A-Za-z0-9]{8,}" "$REPO" 2>/dev/null | grep -viE '\$\{|<REDACTED>' || true)"
if [ -n "$leak" ]; then
  echo "!! POSSIBLE SECRET SURVIVED REDACTION — review before committing:" >&2
  echo "$leak" >&2
  exit 2
fi
echo "Done. Redaction verified clean. Review with 'git diff' then commit."

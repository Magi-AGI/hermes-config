#!/usr/bin/env bash
# Re-copy the live Hermes config + triad skills into this repo and re-redact secrets.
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
  # SOUL.md = the profile's operating doctrine (no secrets); tracked since 2026-10-30 (autonomy contract).
  [ -f "$p/SOUL.md" ] && cp "$p/SOUL.md" "$REPO/profiles/$name/SOUL.md"
done

# Triad skills (markdown SKILL.md + references). Drop transient .bak/.pyc/__pycache__.
SK_SRC="$SRC/profiles/claudetriad/skills/autonomous-ai-agents"
SK_DST="$REPO/profiles/claudetriad/skills/autonomous-ai-agents"
if [ -d "$SK_SRC" ]; then
  echo "Copying triad skills ..."
  rm -rf "$SK_DST"; mkdir -p "$(dirname "$SK_DST")"
  cp -r "$SK_SRC" "$SK_DST"
  find "$SK_DST" \( -name "*.bak-*" -o -name "*.bak_*" -o -name "*.pyc" \) -delete 2>/dev/null || true
  find "$SK_DST" -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
fi

echo "Redacting credentials in config.yaml files ..."
find "$REPO" -name config.yaml -exec sed -i -E 's/(MCP_PASSWORD:[[:space:]]*)\S.*/\1${MCP_PASSWORD}/' {} +
# The key-name group allows a trailing [a-z_]* so suffixed variants (password_hash,
# secret_key, token_expiry, etc.) redact too — a bare "password_hash:" previously slipped
# through un-redacted (a scrypt hash leaked into a prior sync) because the old pattern
# required the key to be exactly "password" up to the colon, not a prefix of it.
find "$REPO" -name config.yaml -exec sed -i -E "s/((^|[[:space:]])(password|passwd|token|secret|api_key|apikey|access_key|client_secret)[a-z_]*[[:space:]]*:[[:space:]]*)(['\"]?)[^'\"[:space:]#][^#]*/\1\4\${REDACTED}/I" {} +
find "$REPO" -name config.yaml -exec sed -i -E 's/(sk-[A-Za-z0-9_-]{6,}|eyJ[A-Za-z0-9._-]{10,}|gh[pousr]_[A-Za-z0-9]{10,}|AKIA[A-Z0-9]{10,}|AQ\.[A-Za-z0-9_-]{10,}|scrypt\$[0-9]+\$[0-9]+\$[0-9]+\$[A-Za-z0-9+\/=]+\$[A-Za-z0-9+\/=]+)/<REDACTED>/g' {} +

echo "Verifying no real secrets survived ..."
leak="$(grep -rinE "magi-agi4President|sk-ant-[A-Za-z0-9]{18}|ghp_[A-Za-z0-9]{30}|gho_[A-Za-z0-9]{30}|AKIA[A-Z0-9]{12}|AQ\.[A-Za-z0-9_-]{18}|eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}|scrypt\\\$[0-9]+\\\$[0-9]+\\\$[0-9]+\\\$" "$REPO" 2>/dev/null | grep -viE 'xxxx|<REDACTED>|\$\{|example' || true)"
if [ -n "$leak" ]; then
  echo "!! POSSIBLE SECRET SURVIVED — review before committing:" >&2
  echo "$leak" >&2
  exit 2
fi
echo "Done. Redaction verified clean. Review with 'git diff' then commit."

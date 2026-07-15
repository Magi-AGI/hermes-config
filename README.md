# hermes-config

Version-tracked, **redacted** copies of the Hermes desktop runtime configuration
that lives under `C:\Users\Lake\AppData\Local\hermes\`.

Purpose: keep a reviewable history of Hermes config changes (compaction tuning,
provider settings, per-profile overrides, etc.) so they can be diffed and recovered
— **without ever storing live credentials**.

## Layout
- `config.yaml` — the default-profile config (redacted)
- `profiles/<name>/config.yaml` — per-profile configs (redacted)
- `.env.overrides.example` — the *non-secret* operational env flags we set by hand
  (the real, secret-bearing `.env` files are **not** tracked here)
- `scripts/sync.sh` — re-copy the live configs into this repo and re-redact

## Redaction
Secret values are replaced with `${PLACEHOLDER}` / `<REDACTED>` before commit — e.g.
`MCP_PASSWORD` → `${MCP_PASSWORD}`. The initial import was scanned and verified to
contain no live credentials, so this repo is safe to push (even publicly).

Credential redaction only. Infra hostnames/IPs (if any appear) are **not** stripped —
tighten `scripts/sync.sh` if you want those gone too before a public push.

## Sync workflow
After changing live Hermes config:

```bash
bash scripts/sync.sh    # re-copies the live config.yaml files here + re-redacts + verifies
git diff                # review the change
git commit -am "config: <what changed>"
```

## Intentionally NOT tracked
- `.env` / `profiles/*/.env` (full of secrets), `auth.json`, `*.db`, logs, caches,
  sessions — all gitignored as a safety net.
- The `hermes-agent` code (that's its own git repo: `Magi-AGI/hermes-agent`).

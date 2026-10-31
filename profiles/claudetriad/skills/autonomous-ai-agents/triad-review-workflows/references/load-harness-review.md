# Load-harness review

Read when a triad reviews a load or capacity test of a service (harness, results, or a production
test plan). Running a load test against production is a production action: The user decides the window,
stop thresholds and abort authority, and says yes once to the described run.

## Rules
1. Dev validation proves the harness mechanics, not production capacity. Keep them as separate
   steps and say so near every number ("Dev throughput is risk evidence, not production capacity").
2. **Encode the production refusal in the harness itself, not only in prose.** It refuses
   `--target prod` unless an explicit production confirmation flag is passed, and the refusal
   happens before any target host is contacted. Verify it mechanically after every edit (for
   example `node --check` the harness, run the prod command without the flag, require exit 2 /
   refusal, confirm no output was written and no host was contacted).
3. Preserve local artifacts even if a print-mode agent hangs or is killed. If harness, results or
   docs exist on disk but no final JSON came back, do not rerun broad load: send a narrow
   continuation that reads the artifacts and writes the checkpoint only.
4. If a first run exposes harness bugs, keep the superseded dataset for audit (mark `do not quote`),
   produce a corrected primary dataset, and state exactly which metrics are valid.
5. Report status classes separately: served 2xx, throttled 429, hard errors (5xx, network,
   timeouts), unexpected 4xx. Fast 401/429 responses must not flatter the latency percentiles of
   real work.
6. Persist raw evidence (per-request samples as JSONL/CSV), not only summary JSON, so reviewers can
   recompute percentiles.
7. If authenticated MCP/tool calls are in scope but credentials are unavailable, do not bypass auth
   or inspect secrets: record the gap and test only safe metadata and auth-reject paths.
8. **Attribute rate limits carefully.** Pass-through CDN headers don't prove the CDN generated the
   response; a body like `nginx/1.18.0` can mean origin `limit_req`, which changes who owns the fix.

## Reviewer questions before a production run
- Does the report infer production capacity from Dev?
- Are stop conditions measured over the intended windows, and is the wording honest about
  rolling-window early aborts after `minSamples`?
- Are 4xx/429/5xx/error classes separate, so refusals aren't hidden?
- Does the harness fetch what real browsers fetch (HTML-only warm vs cold plus subresources), and
  is that stated?
- Are the production window, latency ceiling, server-side metric observer, and rollback/abort
  authority explicit owner decisions?

## Return packet
Exact artifact paths, Dev metrics per stage, what was not proven, production decisions still
needed, reviewer verdicts including `no_verdict` lanes, and prioritized remediation with effort.

## When the participant-facing scope changes
Keep the as-run harness profile and result provenance; add the new scope as an additive proposed
section instead of rewriting history. Re-point every participant target explicitly and list the
now-forbidden systems so reviewers can grep for drift. Produce one pre-go-live checklist (approved
low-traffic window, prod latency/abort thresholds, rate-limit zone/rate/burst/key config, CDN
real-IP restoration, venue egress IP, scoped auth/token, deployed SHAs, named human abort
authority), and separate "needed to run the load test" from "needed for readiness sign-off".

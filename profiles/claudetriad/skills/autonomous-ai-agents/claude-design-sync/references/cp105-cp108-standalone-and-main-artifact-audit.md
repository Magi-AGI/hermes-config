# CP105–CP108 DesignSync lessons — main deck vs standalone bundle audits

Use this as a concrete case study for deck forks where Claude Design creates both a normal project HTML file and a standalone/self-contained bundle.

## What happened

- Claude Design reported CP105 created `Magi Pitch Deck v7.1.html` and explicitly said no standalone file was created.
- Read-only project listing contradicted that: `Magi Pitch Deck v7.1 (standalone).html` existed.
- Main `v7.1.html` was fetched complete and audited clean enough for Lake internal manual review.
- Standalone fetch hit the DesignSync `get_file` 256 KiB cap before the embedded deck template. The retrieved bytes were only a self-extracting bundler wrapper/manifest fragment, not auditable slide content.
- Codex approved Lake review of the main artifact with notes, while quarantining the standalone for any use/share until regenerated or audited through a non-capped channel.

## Durable workflow rule

When a visible deck fork exists, audit artifact families separately:

1. List root files and confirm whether main and standalone artifacts exist.
2. Do not trust a Design paste-back statement like `standalone_created: no`; verify by listing files.
3. Pull and audit the main artifact first if it is the intended Lake review target.
4. If a standalone/self-contained bundle exists, treat it as a separate leakable artifact:
   - do not infer equivalence from the main HTML;
   - do not use/share it until the exact file is audited;
   - if `get_file` truncates at 256 KiB, report `standalone_unverified_due_transport_cap`, not a clean sweep.
5. Prefer regenerating standalone after Lake/CP fixes over spending effort certifying an old bundle that will expire on the next fork.

## Truncation pitfall

A standalone bundle may contain compressed/base64 assets and place the real deck HTML inside a later `__bundler/template` script. A banned-string sweep over the truncated wrapper can return false zeroes because no slide text arrived. Record that as **not run / unavailable**, not PASS.

Red flags that a fetched standalone is only a fragment:

- exact 262,144 byte payload size (256 KiB cap)
- no closing `</html>`
- no `__bundler/template` tag
- zero literal `<section>` elements
- zero `data-speaker-notes`
- long `__bundler/manifest` line ending mid-base64

## Speaker-notes parsing pitfall

For deck audits, positive anchors often live in `data-speaker-notes` attributes. A simple `strip HTML tags` parser may miss them and falsely report absent required text. Decode and include speaker-note attributes explicitly before failing a positive-anchor check.

Minimum note-inclusive scan:

- parse all `<section ... data-speaker-notes="...">` attributes;
- HTML-decode attribute values;
- count non-empty notes separately from visible face text;
- run positive anchors over `visible_text + decoded_notes`;
- run banned/retired strings over both raw HTML and decoded text.

## Recommended reporting language

- “Main `<deck>.html` is ready for Lake internal manual review.”
- “Standalone `<deck> (standalone).html` is quarantined/unverified.”
- “No external/investor sharing; no claim that the whole version family is audited.”
- “If standalone is needed, regenerate after Lake decisions and audit the exact shareable file.”

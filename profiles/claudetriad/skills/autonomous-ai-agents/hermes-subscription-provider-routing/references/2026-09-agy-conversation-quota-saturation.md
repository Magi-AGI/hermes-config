# Agy persistent-conversation quota saturation diagnostic (2026-09)

## Class of issue

Use this note when Antigravity `agy` is used as the Gemini reviewer lane and a long-lived `--conversation <id>` starts returning quota/status errors even though the user's account or a fresh agy prompt appears usable.

## Observed diagnostic pattern

A CP054 reviewer lane showed this split:

```text
agy --version -> 1.1.24
agy path -> C:/Users/Lake/AppData/Local/agy/bin/agy
GOOGLE_API_KEY / GEMINI_API_KEY / GOOGLE_GENAI_API_KEY -> unset in Hermes Git Bash
fresh tiny prompt -> status SUCCESS, response OK
same tiny prompt with stored --conversation -> status ERROR, quota message, response OK
stored conversation usage -> multi-million input-token and cache-read-token totals
```

This supports: the old persistent conversation/context was quota-saturated or otherwise rejected, while the local agy installation/auth route itself still worked. It does **not** prove that the shell is logged into the wrong Google account, and it does **not** prove that agy is using a metered API key when the Google/Gemini API-key env vars are unset.

## Recommended response

1. Do a tiny fresh agy smoke with Google/Gemini API-key env vars unset:

   ```bash
   env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
     agy -p 'Reply with exactly OK.' \
     --mode plan --sandbox --output-format json --print-timeout 90s
   ```

2. Do the same tiny prompt against the stored reviewer conversation:

   ```bash
   env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
     agy --conversation '<stored-conversation-id>' \
     -p 'Reply with exactly OK.' \
     --mode plan --sandbox --output-format json --print-timeout 90s
   ```

3. Interpret the matrix:

   | Fresh tiny prompt | Stored conversation tiny prompt | Interpretation |
   |---|---|---|
   | succeeds | succeeds | old conversation is usable again |
   | succeeds | quota/status error | stored conversation/context is saturated/rejected; start fresh lane |
   | quota/status error | quota/status error | likely account-wide/provider-tier quota, not just the stored thread |
   | auth/model error | any | investigate agy auth/install separately |

4. If fresh succeeds and stored fails, mark the stored Gemini/agy conversation as rejected/quota-saturated in triad state. Start a fresh, fully self-contained agy reviewer lane and explicitly note continuity loss. Do not keep hammering the saturated conversation.

## Reporting hygiene

- Do not print OAuth tokens, credential files, or secret values.
- `agy models` proves authenticated backend/model access, but agy 1.1.x does not expose a reliable `whoami`, `account`, `quota`, `subscription`, or paid-tier command; do not claim the CLI verified the visible Ultra account unless the user verifies it outside agy.
- A response can contain usable reviewer text while the wrapper says `status: ERROR`; treat that as transport-caveated. Count it only when the review block is complete and source-grounded, or get a clean repeat/fresh-lane review.

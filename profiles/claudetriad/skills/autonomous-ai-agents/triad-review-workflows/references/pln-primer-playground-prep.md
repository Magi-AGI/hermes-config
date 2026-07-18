# PLN Primer playground-prep pattern

Use this as a concrete reference when a wiki Primer/tutorial wants to show a runnable example, especially through the Hyperon/MeTTa playground.

## Trigger

A public-facing Primer/on-ramp card wants to include code examples or “run this in the playground” prose, and the source example comes from a repo or runtime with nontrivial imports.

## Pattern

1. **Separate source validity from runtime validity.**
   - A checked-in example with expected outputs can justify explanatory prose.
   - It does not by itself justify “run this command” or “try this in the playground.”

2. **Smoke-test the actual reader path.**
   - Test the live playground health endpoint and a trivial expression first.
   - Test the exact import prologue and exact candidate example.
   - If local CLI instructions are proposed, run the exact command locally, not an equivalent command.

3. **Preserve artifacts.**
   - Save generated snippets, smoke-test JSON/Markdown, and the projected post-patch card HTML under the workstream checkpoint.
   - Point reviewer packets to those artifacts.

4. **Reviewers should challenge run claims.**
   - Ask Codex/Gemini to verify that code snippets, expected outputs, run instructions, and playground claims are all separately true.
   - Treat any broken run instruction in Primer prose as `changes_required`, even when the conceptual example is sound.

5. **If runtime support fails, split the work.**
   - Public card: say only what is verified, e.g. “Full source is public; values shown are the repository’s checked-in expected results. The current wiki playground does not yet bundle the library/import support needed to run this example as-is.”
   - Infrastructure task: describe how to bundle/cache the library or update import support, with acceptance tests.

6. **Machine-check proposed patches.**
   - Extract `old_string`/`new_string` pairs from the corrected proposal.
   - Confirm each `old_string` matches the current raw card exactly once.
   - Apply locally to a projected HTML/Markdown file.
   - Scan the projected card for forbidden claims (private provenance, broken run commands, stale status promises, raw-data leakage).

## PLN 016 concrete lessons

- The live wiki playground ran plain MeTTa (`!(+ 1 2)` → `[3]`) but did not run PLN examples as-is.
- The checked-in PLN import prologue failed under standalone/playground Hyperon 0.2.10:

```text
(import! ... (library lib_import)) → import! expects a destination &space and a module name argument
```

- `git-import!` was syntactically accepted, but the no-network sandbox did not make `PLN/lib_pln` resolvable.
- Inlining `lib_pln.metta` plus stripped `PLN.Query` examples timed out under the 5s playground cap.
- A direct local `metta examples/FlyingRaven.metta` command also failed, so it was removed from card-facing prose.
- The final Primer proposal kept `FlyingRaven` as a source-backed explanatory example while deferring playground runtime enablement to a separate task.

## Safe public-card wording template

```html
<p><em>Full source: <a href="PUBLIC_SOURCE_URL"><code>ExampleName.metta</code></a>. The values above are the example's checked-in expected results. The current wiki playground does not yet bundle the LIBRARY_NAME library/import support needed to run this example as-is.</em></p>
```

Use this only when all three facts are true:

- the public source URL is live;
- expected outputs are checked into the source example/test;
- the playground limitation has been directly smoke-tested.

## Deferred runtime task template

```text
Goal: make <example> run in the wiki playground.
Current blockers:
  - <exact import/runtime failure>
  - <sandbox/network/cache limitation>
Enablement paths:
  - bundle/cache <repo or library> in the runtime image; or
  - preload <library file> as a playground module; or
  - add a curated server-side preset if generic imports are unsafe.
Acceptance tests:
  - trivial playground smoke still works;
  - <example> returns expected values within time/memory limits;
  - sandbox remains network-disabled for untrusted code.
Wiki follow-up:
  - only after acceptance, replace the Primer caveat with a run/playground link.
```

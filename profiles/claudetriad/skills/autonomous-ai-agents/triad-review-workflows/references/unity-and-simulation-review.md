# Unity and simulation review

Pitfalls specific to REVIEWING Unity work in the triad: simulation/tuning slices (Inkling
fluid/thermal), Unity MCP relay verification and TestRunner evidence, UI/visual slices and the
Claude Design lane, interaction-feel harnesses, and rules-engine slices (LedgeTCG/LedgeBoardGame).
Read it before building a packet for, or accepting a verdict on, any Unity slice.

Generic Unity mechanics live in domain skills; load them instead of re-deriving:
- `unity-playmode-verification`: XML/callback verdicts, relay protocol and snippet pitfalls, open-editor
  TestRunner routes, `.meta`/test-scope closure, serialized-field/prefab state, compute precision and
  particle-layout migrations, Play Mode capture mechanics.
- `unity-ui-visual-closeout`: evidence split (tests prove contracts, screenshots prove pixels, Design
  approves taste), frame labels, Design handoff bundle.
- `claude-design-sync`: DesignSync upload/verify mechanics and approval policy.
- `ledge-tcg-rules-engine-architecture`: LedgeTCG board traversal, selector/sequencer, matching,
  movement decisions.

## Evidence tiers: what counts as runtime evidence

Every Unity checkpoint report separates, and never rounds up between:
1. **Source/static**: `git diff --check`, scene/asset YAML grep, source invariants, reviewer reading.
2. **Compile/editor**: pinned-relay identity + compile probe, console error count.
3. **Runtime**: TestRunner XML or a finished callback artifact, scenario-harness metrics JSON, or a
   pixel-inspected screenshot of the real target state.

Vocabulary to use in checkpoints and verdict relays:
- `harness-green`: an out-of-repo/non-Unity harness passed (real source by absolute path,
  Unity-free tests). Provisional; name the Unity-only files it excluded.
- `Unity-native verified`: Unity Test Runner executed the changed tests and produced a current
  result artifact containing their full names.
- `static reviewer-cleared`: reviewers read the Unity-only path; it has not executed.
- `compile/import-only`: exit 0 or a compile probe without XML.
- `meta pending`: new `.cs`/assets without Unity-generated `.meta`; not committable.
- `source-side done; runtime unproven`: the value is serialized and gated correctly but nothing ran.
  Template: "Source-side is done: the value is serialized and the project-owned console spam is
  gated. Runtime is unproven until Unity reloads/compiles and the scenario is rerun."

**No XML / callback marker = no verdict.** Batchmode `-runTests` can exit 0 after import only, with
no results XML and no TestRunner log marker. A relay `TestRunnerApi.Execute` returning
`isCompilationSuccessful/isExecutionSuccessful=true` plus a run id proves the command launched,
not that tests passed. A PlayMode callback lost to domain reload, a relay `UNEXPECTED_ERROR`/NRE
before project code runs, a stale named pipe (`ENOENT` on `\\.\pipe\unity-mcp-*`), or a callback
stall are all transport/harness no-verdicts: never a pass, never a project failure. Record raw run
id, console errors and what was attempted; details and fallback routes are in
`unity-playmode-verification`.

Other evidence rules reviewers should enforce:
- A `test-results.txt` or XML is evidence only for the diff it ran against. If it predates the latest
  change or has fewer cases than the current suite, it closes the earlier slice only.
- Authored-but-unrun GPU tests are no runtime verdict; list them as known-unverified, don't drop them.
- A dynamic-verifier compile error (`CS0029` from `int runId = TestRunnerApi.Execute(...)`, which
  returns a string in Unity 6; stale method names after renames) is verifier drift: fix and rerun.
  `dotnet build` failures on generated solutions are environment noise; Unity's compile status is
  the C# gate.
- Triage console noise by ownership: only entries with project stacks/resource names go to the
  writer; render-pipeline or editor-UI messages with no project frames are environment follow-ups.
  "0 warnings" requires an actual clear + re-query.
- "Playable" is a separate claim from "the engine action exists": the scene/controller may lack an
  input path.

## Relay pinning and control-room routing

- The relay must be pinned to the right project: `--project-path` is matched literally against
  `Application.dataPath` (forward slashes, trailing `/Assets`). With several editors open an unpinned
  or mis-pinned route silently answers from another project, and "connected" in an MCP list proves
  nothing. Every Unity evidence packet starts with an identity probe logging `Application.dataPath`,
  product name, active scene (+ dirty), `isCompiling`/`isUpdating`, `scriptCompilationFailed`,
  `isPlaying`. Evidence from a tool pinned to a different project is discarded, not caveated.
- `initialize`/`tools/list` success proves only that the wrapper started. Protocol, bridge files
  and snippet mechanics: `unity-playmode-verification` (relay transport reference).
- Prefer the project-specific pinned relay server over legacy/generic Unity MCP servers; if only
  the legacy route fails, log it as a local troubleshooting note and don't block game work on it.
- If Hermes-native tools for a newly added MCP server (`hermes mcp add` + `mcp test`) aren't in the
  current catalog yet, route through the persistent Claude Code session (read-only probe, narrow
  `--allowedTools` naming the exact MCP tool) until a new session exposes them. A read-only
  `Unity_GetConsoleLogs` checkpoint (`compile_clean: yes|no|unknown` + exact errors) is the first
  health gate.
- After a timeout, run the bounded identity probe before any restart. If it passes, the relay has
  recovered: use it at once for the pending TestRunner batch. Escalate (reopen the active scene,
  relay/editor restart) only if it fails, protecting unsaved scene edits. Never harden one timeout
  into "the relay is broken".
- Killing Unity, deleting `Temp/UnityLockfile` or closing the user's editor to run batchmode can lose
  other work: ask the user one plain yes/no first.
- Keep probe scripts, raw outputs, screenshots and control-room state outside the repo.

## MCP-first cadence for a new Unity game workstream

When the user starts a Unity game workstream and asks for project MCP tooling, don't open with a full
writer/reviewer implementation loop:
1. Configure and verify the pinned MCP route (identity probe, tool list, console access).
2. Report only proven capability: what's connected vs unavailable.
3. Do a bounded read-only orientation over the design/source repo: authoritative sources,
   implemented surfaces, design/code tensions. Label it orientation, not a plan.
4. Ask the user one rules question at a time (the single most-blocking fork, not a menu).
5. Start triad implementation when the user says go for that phase (a plain yes is enough).
6. Treat old deadlines as historical once the user reframes scope; keep their latest corrections as
   governing notes so stale `state.json`/todos don't pull the session back to a broader plan.

## Dirty-stack classification: clean baseline vs current mirror

When the live tree is dirty, several slices are interleaved, or the open editor may be skewed,
classify test failures with two disposable worktrees outside the live repo instead of trusting a
single manual export:
1. **Baseline worktree** at the committed tip/merge-base; run the same TestRunner command.
2. **Mirror worktree** at the same commit plus the live state (`git diff --binary` applied with
   `git apply --whitespace=nowarn`, plus every file from `git ls-files --others
   --exclude-standard`). Include local `file:` packages from `Packages/manifest.json`.
3. Run graphics-enabled for compute/GPU tests; label `-nographics` results as confounded.
4. Parse `<test-case result=...>` XML (the UI can merge failed+inconclusive into one count).
5. Classify each residual: slice-owned / baseline debt / flaky-unrelated (passed in baseline and an
   earlier mirror) / stale expectation. A manual export disagreeing with both is "to recheck".
6. Route only slice-owned failures to the writer with exact XML/log paths; the writer edits only
   the live repo, never the verification worktrees.
7. Baseline debt or flaky residuals: proceed and report. Ask the user only for a genuine tradeoff (e.g.
   starting a migration that would confound current evidence).
8. If a destructive reset (`git clean -fd`) is blocked by policy, don't route around it: use a fresh
   detached worktree.

## Reviewing simulation and tuning slices

Simulation tuning is where source, serialized data, live editor state and player-visible behavior
diverge most. Reviewers should challenge each of the following.

### Evidence layers and default-surface alignment

A tuning knob can live in (at least) five places, and any one can silently shadow another:
1. C# code default / default struct (e.g. a `Cp8Defaults`-style shipped-defaults struct);
2. runtime context object;
3. inspector `[SerializeField]` initializer on the driver component;
4. active scene YAML (a scene-pinned component value ignores later C# initializer changes);
5. tests pinning shipped or legacy fixture values.

Checklist before anyone says "tuned":
- All five agree, verified for the active scene through `SerializedObject.FindProperty` on the live
  component (a YAML grep misses fields not yet serialized; the C# initializer proves nothing).
- A value the user liked at runtime in the Inspector is lost on reload unless code default, serialized
  field and scene file are all updated together.
- The open scene holds the new values: disk can change while an already-open scene keeps stale ones
  (reload if clean; ask before reloading a dirty scene).
- Legacy fixture defaults stay intentionally separate from shipped defaults so old kernel tests keep
  their numbers.
- **Default-dependent tests and comments**: when a default moves, tests that call the defaults struct
  can encode the old arithmetic without containing the old literal. Re-derive expected values from
  the model (a live result that re-derives exactly from the new constants is a stale expectation,
  a test-only fix, not a regression). Don't accept a writer's "dependency scan clean" without
  spot-checking named default suites.
- New tunables must enter any rebake/invalidation signature, or inspector retunes do nothing.
- New ScriptableObject fields are force-serialized through `SerializedObject`/`SetDirty`/
  `SaveAssets`, not hand-edited YAML; a `[CustomEditor]` overriding `OnInspectorGUI` hides them
  from designers until it draws them. Mechanics: `unity-playmode-verification` (serialized fields).
- Compute code may live in local `file:` packages; check `Packages/manifest.json` before concluding
  a writer doesn't exist.

### Verify every writer, not the one under edit

- Before changing a field's baseline, or when "the world drifts", inventory every writer and sink
  across the project and sibling packages (reset paths, injection stamps, sources, transitions,
  relaxation, both ping-pong buffers, test helpers). A cycle whose legs all remove energy is a
  ratchet. If the fix would reverse earlier tuning or needs new sink behavior, surface it as a
  design decision rather than inventing semantics.
- A mass-only reaction that should also change energy is a fake fix: if a pass only swaps particle
  buffers it cannot cool a cell however much mass it removes. Check whether the pass reads/writes the
  energy field at all.

### Compute state persists: stale uniforms and unbound resources

- `ComputeShader` uniforms and bound buffers persist across dispatches and tests. Every dispatch
  path and every direct test helper sets every uniform the kernel reads (even when the feature is
  off) and binds a seeded or zero buffer; test order must not matter. Reviewers ask for a
  stale-uniform regression check.
- Bind every declared resource on every dispatch of a kernel even when a coefficient is zero: Unity
  validates declared resources at dispatch time, and a uniform branch is not a substitute.
- When no buffer exists, upload the gate value that makes the shader's own guard skip the read.
- Queue paths that run before solver constants must upload their own uniforms; swap ping-pong
  immediately after writes.
- **Hybrid-build skew**: after a compile error Unity can keep running the last good C# assembly while
  shaders/assets reimport, so a new uniform reads as its default `0`. Before accepting or rejecting a
  playtest feel report that follows a compile-error checkpoint, verify a fresh compile through the
  pinned relay and that every new uniform/scene/asset pin is live.
- A compile error reported after agent edits that no longer shows on disk: read the exact current
  region, then trigger a fresh compile through the pinned relay; don't assume either side is wrong.

### One-shot vs continuous

- Formation events (freeze/condense/ignite, typed-ink temperature stamps) should be one-shot: stamp
  or consume once, scaled by the amount actually converted. Persistent materials should not keep
  radiating every frame.
- Post-formation change should be driven by the real model (conduction raises/lowers the value; a
  transition converts only past threshold, capped by the available budget). Remove independent
  cosmetic fades on a channel that should be model-driven.
- Contact chemistry (pairwise, product matrix) and thermal phase change (local, single-cell,
  thresholded) are separate systems; conversion (product matrix) and motion (impulse matrix) are
  separate knobs. If feedback names one, tune only that one and say so. Contact-created ink does not
  inherit injection temperature.
- In externally stepped simulations don't use `Time.frameCount` as a one-shot diagnostic latch: one
  Unity frame can contain many sim steps and flood the console. Use a debug flag + instance latch.

### Thresholds, masks and caps

- Verify relationships, not literal values: a threshold gated on concentration must be reachable
  from the actual authored input (brush amount, stamp value). An unreachable threshold makes all
  tuning behind it inert.
- One threshold reused for two physical concepts (flow obstacle vs thermal-solid classification) is
  a bug class: decouple into separate thresholds and state the relational invariant
  (`thermalSolid <= brushAmount < obstacle`), upload each separately.
- A dead band between paired thresholds (freeze < melt) lets a phase sit where it physically
  shouldn't; closing it relies on gate strictness at the boundary. After closing it, tune rates/costs
  rather than reopening it.
- Feel complaints are often rate problems, not threshold problems. Use exact-value tests (and
  conservation) rather than `> 0`/`< 1`, which pass both the gentle and the broken behavior. Isolate
  cascades (zero the neighbor transition's rate) when testing one transition.
- Diminishing returns: separate inspector `[Range]`, `[Min]`, runtime shader/C# clamps, and
  downstream solver effects (projection, dissipation, CFL/advection stability, storage precision). A
  huge coefficient can saturate a final per-cell clamp so further increases are no-ops. Cap math
  must use the shader's actual neighborhood-weighted term, not single-cell concentration.
- Unit defects masquerade as "needs more tuning": check dt-normalization (per-frame `lerp` vs
  `1 - exp(-rate*dt)`) and reachable neighbor equilibria before inflating knobs.
- Sentinel discipline: if `-1` means "sink", other negatives hard-error rather than delete; editor
  pickers show the sentinel distinctly and never clamp invalid values into slot 0. An authoring gap
  found after runtime tests pass is still blocking.
- Clamp source amounts before computing conversion; regression tests use asymmetric coefficients
  (equal ones can cancel under a sign bug).

### Conservation: neighborhood products plus local clamps mint mass

A zero-sum pairwise column still mints mass if products use neighborhood adjacency but consumption
clamps against only the current cell (perimeter cells clamp negatives to zero, production stays).
Reviewer diagnostic: decode slot order and pair columns; check each nonzero column's sum AND whether
its products feed other reactions; confirm the group is listed in the active scene (unlisted assets
do nothing); look for independent per-channel clamps before blaming coefficients. The fix is
event-level limiting (scale the whole stoichiometric vector by the local limiting reactant, shared
budget across pairs), applied to any impulse path built from the same products too.

### Diagnostics must mean what they claim; tests named honestly

- Before retuning on a harness metric (e.g. a "heat drains first" flag), read the harness code that
  computes it. A final-sample gap is not a rate/flux measurement and is not a standalone reason to
  change a cost.
- Name each test by what it runs: HLSL kernel behavior vs C# source-ordering/wiring guard vs full
  driver composition. A test whose name or comment claims mass but asserts only heat is a blocker.
  Source-text wiring tests are disclosed as such.
- A field-only diagnostic probe must be structurally unable to write real mass: intercept a
  "one past the enum" probe index before any `Clamp(index, 0, Count-1)` guard (else it silently
  paints a real channel), make its queue type unable to express mass writes, suppress side effects
  (force injection), add a negative regression proving real channels unchanged, and audit every
  UI/brush/test surface that clamps to the real range.
- Tiny-grid tests can pass trivially: sub-pixel backtraces (`velocity*dt` far below one cell), or
  borrowing velocity from unrelated neighbors. Use geometry/velocity that actually crosses the
  boundary, zero and assert unrelated neighbors, and prefer strict-vs-legacy contrast assertions.
- Stale comments inviting a rejected model are blockers. Retire a superseded escape hatch rather
  than zeroing its knob; a zeroed knob can leave the old path live (`lerp(a, b, 0) == a`).

### Runtime-style scenario reproducing the player setup

When the complaint is "the fix isn't coming through in playtest", a static unit is not enough:
- Build a scenario harness that runs the real composition (real source/emitter path, obstacle
  rebuild, boundary clipping, advection, diffusion, interactions, pass order) against the setup the
  player actually used (e.g. a continuous directional emitter aimed at a controlled wall; sustained
  or sweeping contact at a spreading front, not just direct-on-cell).
- Record raw regional metrics over time in JSON (face/front/beyond: channel densities, energy
  avg/max, obstacle coverage, velocity/flow averages) plus screenshots; velocity PNGs alone can't
  distinguish "never got moving" from "moved but was stopped". Assertions should localize where the
  chain fails (contact reaches face, energy enters, mass converts, conservation, re-formation).
- Seed raw buffers directly rather than via public injection when the harness needs a precise
  concentration (injection is additive; repeated passes cross thresholds silently). Write both
  ping-pong buffers, initialize the energy field, clear velocity/pressure/obstacle and any
  out-of-pair snapshot RTs, then step. Report max obstacle coverage over the whole series.
- Keep the lane clear of built-in static geometry (or disable it and report static vs ink coverage
  separately); a guard test can assert the lane constants avoid it.
- A velocity snapshot taken before boundary clipping for a special transport path must be cleared in
  every reset and seeding path, especially when it is a single RT outside the ping-pong pairs.
- Record which model mode was used when an A/B runtime override exists; add a long ambient
  subscenario when needed to separate "never reaches" / "drains before entering" / "re-forms".
- Never claim playtest readiness until the scenario ran and its metrics and screenshots were
  inspected. Source/YAML verification never proves how a visual border looks; that needs the user's
  playtest with the relevant debug view.

### Separate mechanisms in combined feel requests

When the user asks for several feel changes at once, map each complaint to its mechanism before editing
(e.g. obstacle threshold controls velocity blocking; a group's pair columns control contact
conversion speed; transition knobs control cascade formation; injection temperature controls
absolute persistence of directly painted material). Scale a pair's production and consumption
together to keep columns balanced. If the complaint targets directly painted material rather than
formed material, present the model choice as a design gate instead of silently changing the model.
Distinguish raw mass, channel conversion and render gradient before blaming dissipation: a channel
can render white/vanished while mass remains; add raw-channel debug views first.

### Layout and precision decisions are design gates

A struct that "should" use a precision alias may be float-sized on purpose (CPU stride, readback
mirrors, cross-backend promotion). Audit before "fixing" drift, and present options (document +
stride guards / source-only rename / true migration with multi-backend validation / defer) rather
than forcing a choice. A true migration is its own bisectable slice. Before routing a resumed
migration to reviewers, run cheap audits against the plan (stale layout comments, index ranges,
hardcoded array sizes, `.meta` claims) and fix those first. Mechanics:
`unity-playmode-verification` (compute precision and layout reference).

### Reviewer focus prompts for simulation slices

Beyond the checks above, ask whether high values violate advection stability, whether a threshold
change has non-target side effects (e.g. altered obstacle/velocity behavior), and, for a new model,
whether motion should stay a raw impulse or move to energy-driven buoyancy/curl (raw pressure
injection into an incompressible projection solver is usually cancelled; curl survives it).

## Inkling-specific notes

- Heat is a separate scalar layer (ping-pong RT), not a particle field; keep particle layout,
  ink enum and pigment totals untouched when adding thermal behavior.
- `neutralTemperature` (relaxation/clear target) and `minTemperature` (clamp floor) must be separate;
  clearing the heat buffer to zero flash-freezes the first frame. Inverse-pair invariants
  (`freeze <= melt`, `condense <= boil`) replace a global cold-below-hot ladder.
- Obstacle masks come from the InkTools package and are rebuilt every step; raising an ink's
  `obstacleThreshold` shrinks the blocking fringe inward. Per-ink thresholds live in `InkTypeDef`
  assets, not affinity groups; Inkling often has unrelated dirty work nearby, so focus diffs on the
  touched assets.
- An `AffinityGroup` product matrix can only produce inks in its four slots. For a new contact
  reaction, add a narrow dedicated group rather than reviving a retired broad group; keep its
  thermal lists empty so global defaults aren't replaced.
- Whether heat crosses obstacle ice by conduction only or also by transport is a user decision that
  has changed before; encode the current one in runtime-style tests and shader + dispatch guards.
- Electricity/plant growth: direct maturation and neighbor spread are separate mechanisms; confirm
  which one a "grow like X" request means, gate spread explicitly on destination substrate, and
  include a dry-but-seeded negative test. "Metal" is a render alias, not a particle field. Check the
  prior demo under `References/Inkling` before changing semantics it defined.

## Interaction-feel slices

For narrow gesture slices (wheel zoom, drag-pan, hotkeys, locked-mode gates):
- Separate source correctness (provable by review) from feel (not provable by review). Package the
  behavior delta labelled `main:` vs `WIP:`, say whether the change removes a capability, and ask
  reviewers to check hidden coupling (private fields, call sites, locked-mode gates, platform input
  branches, serialized fields).
- Prove mechanics with a temporary Play Mode harness: temporary objects destroyed in `finally`, the
  real component, queued Input System events, dispatch via `SendMessage` (no production test
  hooks), pointer positions computed from the target rect so the harness doesn't silently exercise
  a fallback path. Regression-check the untouched sibling gesture and locked modes; end with Play
  Mode off, scene not dirty, console 0. Dynamic assemblies may lack `ENABLE_INPUT_SYSTEM`:
  reference `UnityEngine.InputSystem` directly.
- Don't block a tiny feel slice on a missing reviewer; note the gap. Commit locally once mechanics
  are proven; the PR and any "feel is fixed" claim wait for the user's hands-on feel check. A local
  throwaway experiment for the user to try is often the right next step.

## UI and visual slices

### Metrics are not pixels

- Non-zero `RectTransform` bounds prove active/non-zero size, not that rows fit, buttons don't
  overlap text, or the right canvas is on top. A screenshot finding that contradicts metrics is a
  blocker.
- Screenshots are untrusted until the coordinator opens them (not a sub-agent's description).
  Correctly sized PNGs have turned out to be title/lobby screens: bootstrapping the controller
  directly can leave the lobby canvas over a valid board state. Quarantine and rerun with proof of
  both gameplay state and visible canvas stack.
- Filter probes by `activeInHierarchy` (stale inactive duplicates give false passes). A low active
  presenter count can be a view mode; prove board count from state.
- Edit-mode captures of runtime-instantiated UI show nothing: a Play Mode baseline is needed.
  Entering Play Mode is asynchronous; poll before concluding.
- Camera captures can omit ScreenSpaceOverlay UI; a runtime-only switch to ScreenSpaceCamera proves
  panel layout, not the production GameView path. Disclose it to Design.
- A smaller 16:9 capture is not portrait/phone proof (`Screen.SetResolution` is a no-op in the
  Editor; use `PlayModeWindow.SetCustomRenderingResolution`, check PNG dimensions).
- Static PNGs can't prove animation/pulse timing; a one-shot effect already inactive in "entry"
  frames means only steady state was verified.
- Audit filenames against what pixels show before upload/PR; a misnamed screenshot misleads every
  later reviewer. Recurring stray marks (e.g. a cursor-following ghost) may be intended affordances:
  check the source before reopening them as bugs, and park/log them in handoffs.
- Capture mechanics (resolution, real UI routes, frame validation, PrintWindow fallback): see
  `unity-playmode-verification` (Play Mode capture reference).

### Evidence classes for gameplay-triggered visuals

Don't collapse these into one claim; report which were achieved:
1. **Injected visual state**: state set through the same public runtime API the real path uses
   (never by toggling GameObjects). Proves rendering/layout only; label it `injected_visual_state`.
2. **Local gameplay trigger**: a real local move through the real click/event pipeline and rules
   validation fires the trigger.
3. **Network trigger**: remote submissions/updates carry enough metadata to reproduce it (often they
   don't; scope that gap separately instead of folding it into a local-trigger pass).
4. **Pixels**: inspected screenshot on the real surface.

Harness rules reviewers should hold writers to:
- Seeding via public state APIs is acceptable setup, but the assertion under test is driven by real
  production events; never call the method under test directly.
- Check lifecycle with set -> clear -> set-on-second-target (exactly one, zero, one) and drive
  clearing through real actions (Undo, End Turn), not direct calls.
- Avoid auto-advance/auto-skip confounds: seed a legal state with a known legal move before manual
  turn controls. If a natural hold state may be unreachable, run a dry planner (simulate candidate
  moves against the rules and auto-skip predicate) or a click-driven exhaustive harness before more
  blind Play Mode iterations; if it is unreachable, report source + injected proof honestly.
- Evidence files are written right after each subcheck so a max-turns exit leaves classifiable
  evidence; after an interrupted run, verify binding, exit Play Mode, collect console, check repo
  state, then classify only evidence read back.
- Restore exact PlayerPrefs keys touched and Game View resolution; avoid network routes unless
  asked; Play Mode off at the end. A dev-only test hook comes only after source-edit-free routes
  fail, labelled as a source change needing review.

### Bug classes reviewers should trace in UI source

- Mode setters that change visibility without rerunning dependent caption/state logic (caption
  stays stale). Setters should idempotently reassert side effects; verify geometry and text on
  entry and exit.
- UI driven by controller-local hints not in game state (selection, move-in-progress): trace every
  mutation of those hints, and centralize paired visual statements (headline + affordance) in one
  refresh helper called wherever the hint changes.
- Fit-to-viewport routines that measure only the root rect miss attached chrome; predicted headroom
  must say whether it is an absolute floor or an additive margin (`max(localMaxY, half + floor)`,
  not `+=`).
- Event subscriptions from re-entrant setup: detach the old instance, `-=` then `+=`, detach the
  exact instance in `OnDestroy`.
- Buttons that trigger rebuilds of their own GameObject: exercise `onClick.Invoke()`, not only the
  layout API.
- A primary/"ready" affordance should mean the intended user question, not raw button legality;
  check product semantics (auto-skip, immediate phase transitions) before assuming a hold state
  exists.
- Layout-group failures recur: parent `childControlWidth/Height=false` ignores child
  `LayoutElement` sizes; `ContentSizeFitter` over stretch-anchored chains collapses to `0x0`; two
  layout groups on one object fail silently. Deterministic sizing is the usual fix, verified with
  Play Mode pixels plus rect metrics. Semi-transparent takeover backdrops bleed through; fixed pixel
  rows are localization debt.
- A WIP file can mix a useful hunk with one that reverts an already-merged fix (e.g. a layout flag
  flipped back): main is authoritative; re-derive only the new hunk.

### Review-packet shape and reviewer order

- Package tracked diff plus full contents of untracked `.cs`/`.meta` (`git diff --no-index /dev/null
  <file>`), `git status --short --untracked-files=all`, pre-existing dirty files called out.
- Include pre/post screenshot paths, exact changed files, console count after compile/domain
  reload, Play Mode cleanup status, PlayerPrefs before/after, runtime metrics for target bounds, and
  inspection notes (clipping, overlap, blank placeholders, bleed-through, readability).
- Source reviewers (Codex/Gemini) own compile/API/scope; Design owns hierarchy, placeholders,
  overlay opacity, HUD visibility. Route screenshots to Design after code reviewers.
- Useful reviewer focus: do new layers interfere with raycasts, hover labels or pulses? can HUD
  collide at common resolutions? are rendering methods present but uncalled? do local and remote
  paths carry the same event data? can undo, reset, game-over or reconnect bypass cleanup?
- Collapse/overlap fixes can close with robustness notes (scroll reachability, phone work) named
  as carry-forward.
- The user prefers changes made in the real in-game UI over detached mocks. Label any toggle as
  in-game, editor-only, screenshot-only or mock-only, and point to the exact surface/moment when a
  change is subtle.

## Claude Design as a review lane

Claude Design reviews visible artifacts and design intent; never ask it about compile/runtime
truth, PlayerPrefs cleanup, branch cleanliness or CI. Upload mechanics and approval policy:
`claude-design-sync`; bundle shape: `unity-ui-visual-closeout`.

- The handoff is built outside the repo, independently verified, invalid captures excluded. Design
  can't read a local Hermes path: give it an uploaded prefix or a self-contained paste block.
- Ask visual/product questions only and say source and runtime metrics were reviewed elsewhere.
  Metrics-only design review is acceptable when screenshots are genuinely blocked, stated plainly
  with the exact blocker; never substitute stale/title-screen PNGs.
- If a DesignSync write is refused at runtime pending approval in the current chat, that consent
  block is authoritative: stop and ask the user plainly; don't route around it.
- Verdict block: `TRIAD_DESIGN_REVIEW` (schema in `persistent-agent-triad` SKILL.md, Packet and verdict format).
- On `approve_with_notes`: save the review verbatim, relay it to Claude for a no-write
  `TRIAD_RESOLUTION` classifying every note. Blocking issues and cheap in-scope
  `recommended_before_commit` items go back to the writer, constrained to the named element;
  ordinary polish is recorded as carry-forward in the PR body, not folded in late. Notes that would
  touch hard-excluded files stay carry-forward unless the user asks. Factual questions with a concrete
  threshold get source constants checked and routed to Claude, not reflexive patches.
- Don't silently apply a cosmetic tweak after approval: the committed visual state matches the
  reviewed evidence unless the user picks the tweak. Classify outcomes as ready-to-commit, fully closed
  (natural-path evidence or a user waiver for every claim), or carry-forward polish, and say which
  claims have natural-path vs injected/source-only proof.
- Before commit after design approval: round-trip resize and breakpoint probe (responsive changes),
  console clean, PlayerPrefs restored, `git diff --check`. For a multi-fix UI stream, run one
  end-to-end walkthrough smoke (title to board to settings, route round-trips leaving exactly one
  overlay, final portrait check); if it passes, ship rather than adding more polish patches.
- Screenshot truth needs the worktree the editor/relay is bound to, not a clean sibling. If it is
  dirty, split clean targets from dirty-owned ones and stage explicit paths only.

## Rules-engine slices (LedgeTCG / LedgeBoardGame)

Architecture content is owned by `ledge-tcg-rules-engine-architecture`; the review-side lessons:
- When the user raises Forge, a full rules engine, stack/priority, continuous/replacement effects or card
  scripting, or a small draft starts implying engine architecture: pause review/commit of the draft
  (save tracked + untracked patches), route a read-only architecture packet to the Claude lead, and
  resume code once the user accepts the seam for the next slice. Forge is a seam map, not code to port.
- Capture the user's mechanics decisions verbatim in the governing packet before coding; after a scope or
  sequencing correction ("one rules topic at a time"), write the correction into the packet. Keep
  slices narrow with explicit non-goals (no content import, UI wiring, wiki writes or commit unless
  required).
- Reviewer `approve_with_notes` on mechanics is often decision-bearing (friendly fire vs whole-space
  rejection, ownership vs control, execution ordering, UI reachability): relay to Claude for a
  user-facing resolution; Hermes doesn't decide mechanics.
- Explain open design forks to the user in plain language, not engineering shorthand.
- A writer timeout with useful partial tests: keep partials and resume the same session with a
  continuation packet; preserve reviewer `conversation_id`s across rounds.
- Review nits: incidental `packages-lock.json` churn isn't slice-owned; a `default:` branch in a
  growing phase enum should become explicit cases plus a throw; forbidden-symbol greps can trip on
  explanatory comments, so describe the convention instead of naming excluded classes.
- For dead UI, say "constructed but functionally unreachable (no user-facing `Show*` call site)"
  rather than "zero references".
- Sequence constraints like "configure seat count before `Start`" (calling it later correctly
  throws) are harness sequencing, not bugs to fix in a probe.

## Closure: commit, PR and merge for Unity slices

- New `.cs` files need Unity-generated `.meta` companions (never hand-authored GUIDs); a missing or
  orphaned `.meta` is a commit blocker, a non-blocking note in review.
- Stage explicit paths from the accepted scope (plus `.meta`); after commit, `git show --name-status
  HEAD` shows exactly those paths and nothing is left staged. Report leftover unrelated dirt
  separately. Keep Play Mode exited before branch mutation.
- For compile-coupled WIP batches (several panels wired through one orchestrator), slice by
  compile-coherent hunks, not files, and compile-check right after staging.
- After the writer reports commit/push/PR (including after `error_max_turns`, which often follows a
  successful push), verify independently: local HEAD equals remote branch and PR head, `gh pr diff
  --name-only` is exactly the allowed list, PR open/mergeable, `gh pr checks` reported honestly
  (`statusCheckRollup: []` is "no CI signal", not a pass), PR body records Unity/runtime/reviewer
  evidence (including Design verdict, carry-forward notes, excluded dirty files). Don't rerun a
  mutating commit prompt after a max-turns exit; read state first.
- Merging is a separate step from opening the PR: ask the user one plain yes/no with the PR number, head
  and checks state stated; a plain yes authorizes it. After `gh pr merge --squash --delete-branch`,
  verify rather than infer: PR `MERGED`, merge commit, `origin/main` and local `main` at it, merge
  diff contains only the allowed files, feature branches gone. Build the user-facing report from
  these verified facts.
- Comment-only reviewer notes on a tiny slice: a no-tools Claude checkpoint plus a quick second
  reviewer pass; no full PlayMode rerun if logic verification stands.
- If the commit lane's Claude session is gone, send a self-contained exact-stage-path commit packet
  to a fresh invocation; Hermes still doesn't do tracked repo writes. Claude resume is scoped to
  the working directory that created the session (nested Unity project dirs).
- Long runtime passes run as tracked background processes; an interrupted pass gets a "continue,
  don't restart" packet naming existing artifacts and the exact missing evidence.

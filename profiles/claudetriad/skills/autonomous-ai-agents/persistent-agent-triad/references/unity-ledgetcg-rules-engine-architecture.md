# Unity LedgeTCG Rules-Engine Architecture

Scope: LedgeTCG rules-engine architecture decisions and the planning gate that governs them — board/traversal order, stack/priority rules, and the Forge-seam-map process, distilled from the early LedgeTCG architecture-review checkpoints (sources: `ledge-tcg-forge-architecture-board-order.md`, `ledge-tcg-forge-behavior-tree-architecture.md`).

## Trigger / when to apply
Apply when Lake mentions Forge/card-forge, a full rules engine, stack/priority/APNAP, continuous/replacement effects, zone movement, card scripting/import, or when a small LedgeTCG gameplay draft starts implying broader engine architecture.

## Process rule when this gate opens
1. Pause implementation, review, and commit activity for the current draft; keep exploratory diffs (e.g. movement/recovery drafts) uncommitted and unreviewed, saved as tracked + untracked patch bundles.
2. Route a read-only architecture packet to the persistent Claude lead before more code.
3. Use `E:/GitHub/Magi-AGI/References/forge` (a mature MTG rules-engine, "Forge") as a **seam map, not a source tree to port** — borrow architectural questions (stack/priority/APNAP, continuous/replacement layers, cost payment, zone-movement chokepoints, fixed-point/loop handling, card/effect data modeling), not code.
4. Resume code only after Lake approves the specific architecture seam for the next small slice.

## Ledge architecture decisions (captured / corrected)
- Stack/priority/APNAP-style rules are expected from the start — not MTG-only, do not dismiss.
- Continuous/static-effect and replacement-effect ordering is **board-layout / behavior-tree driven**, not a direct MTG CR 613 clone: cards in play are arranged like a behavior tree, and the same traversal drives both continuous-effect application and default/auto action order.
- Cards in play form a deterministic traversal: zones → spaces → stacks → cards. A cached ordering is acceptable if invalidated on move/place/remove.
- Non-play visible zones are simple stacks. Default visible-zone traversal: `play -> discard`; if hidden zones become visible: `play -> hand -> deck -> reserve -> discard -> void`.
- Play-zone traversal is actual **DFS** over occupied hex neighbors in each player's local facing:
  - DFS seed = back-most then left-most occupied space (the core card will typically be there).
  - Neighbor tie-break = most-forward then most-left, unless a selector/sequencer changes the route.
  - Empty hexes are **not** traversal nodes.
  - If DFS cannot reach an isolated occupied cluster, the resolution must be explained in plain language before deciding — options are: skip unreachable cards, restart from the next unreached back-left card, or require connected placement. Avoid engineering shorthand like "disconnected components" when talking to Lake.
- In-play stack traversal is visually top-to-bottom. Instant-stack contribution follows push order: push the in-play top card first, then the next; normal stack resolution then tends to execute the bottom visual card first, while responses/reordering can intervene.
- The board-order design must explicitly answer what happens when a later node affects an earlier node: **later-only** effects, **fixed-point iteration**, or **category passes** — this is a live open design question, not yet decided.
- Loop handling: v1 may detect/freeze/diagnose to prevent lockups; long-term intent is to ask the causing player how many repetitions and shortcut/simulate the loop's output.
- Engine layer chooses default actions; card actions execute in printed order; if unspecified, use an engine default such as move-then-attack.
- **One free move per card per turn** is central to the design (see CP007 lesson below) — not incidental.
- Energy/sources are analogous to mana/lands, except Ledge sources produce counters on cards/spaces rather than mana in a shared player pool.
- Combat should be **Hearthstone-like activated Fight/Attack abilities**, or an optional default-action chooser — not MTG attackers/blockers. Keep auto-battler/default-choice logic outside the core rules engine so the player can confirm or override.
- Confused matching can auto-select allies via color/proximity; CP004-style hard ally rejection is provisional and may be the wrong long-term shape.
- Prefer plain C# **composition** (component/entity style) over deep inheritance (or a monolithic `Card.java`-style object) unless dynamic gameplay components later justify Unity DOTS/ECS.
- The wiki remains the definitive online card source; a local cache/copy is acceptable for speed. Do not invent a Forge-style `cardsfolder` script language unless explicitly chosen.

## CP007 movement / "Down" recovery lesson
There is no precise Ready/untap step. Actors get one free move action, usually before attacking but allowed in any order. Consequences:
- Keep orientation primitives such as `Up()` / `CanUp()` if already drafted.
- Keep the free-movement action central to the design, not parked as a side mechanic.
- **Add/plan a missing limiter**: one free move per actor per turn (or per Execution phase). Without this limiter, `Fight -> Up -> Fight -> Up...` becomes unlimited within one Execution phase.
- Confirm the burst-vs-sustain consequence before implementing: a standing card that spends no move can potentially Fight down the ladder multiple times in one turn and risk confusion/unconsciousness, while sustainable fighting uses the free move to recover.

## Recommended planning artifact: "Board Order Specification"
Before further implementation, produce a spec covering:
- player/zone order, including APNAP/active-player ordering;
- space order within a zone;
- stack order within a space (over-to-under or bottom-up);
- cache invalidation rules;
- later-only vs fixed-point vs category-pass continuous-effect resolution;
- whether the same traversal drives both continuous effects and default/auto action suggestions;
- how zone movement hooks replacement effects;
- a worked example showing local facing, DFS visit order, stack top-to-bottom traversal, instant push order, and default action order.

Sequence: (1) draft the Board Order Spec with worked example, (2) resolve the isolated-cluster rule in plain language, (3) draft the selector/sequencer card model next (it turns traversal from a static order into an interpreter and affects caching, mental effects, and default action selection) — only after these planning artifacts are accepted should code review/commit resume.

## Open questions to carry to Lake
- Is the free-move limit per actor per turn, or per Execution phase?
- Does the same board traversal drive both continuous effects and default action order?
- Should effects be later-only, fixed-point, or category-pass?
- What is the canonical zone/space/stack traversal order?
- Is component/entity-style plain C# composition, Unity DOTS/ECS, or just an architectural preference to avoid inheritance?
- For v1 stack scope: full priority passing now, or a simpler resolve queue until response cards exist?

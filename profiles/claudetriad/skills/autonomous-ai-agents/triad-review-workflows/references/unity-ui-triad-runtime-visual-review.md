# Unity UI triad runtime + visual-review lessons

Use this reference for Unity UI slices where source, runtime metrics, and actual pixels can disagree.

## Pattern

1. **Package new files explicitly.** `git diff` omits untracked C# and `.meta` files. Reviewer packets must include either staged diffs, `git diff --no-index /dev/null <file>`, or full file contents for every new file.
2. **Run source reviewers after every source fold-in.** If a layout/runtime fix changes source after Gemini/Codex approval, prior approvals are stale. Reroute a focused packet with only the new diff and updated evidence.
3. **Do not let metrics replace pixels for visible UI.** Runtime geometry can prove active/non-zero bounds but still miss overlap, clipping, density, or background bleed-through. Capture and inspect a real screenshot before Claude Design handoff whenever the slice changes visible layout.
4. **Treat screenshot findings as blockers when they contradict metrics.** A non-zero `RectTransform` does not prove rows fit inside a glass panel or that buttons do not collide with text.
5. **Route screenshots to design after code reviewers.** Source reviewers can approve compile/API and scope, but visible hierarchy, empty placeholders, overlay opacity, and whether underlying HUD should show through belong to Claude Design.

## Unity layout pitfalls observed

- `ContentSizeFitter` may collapse a host when its child chain is stretch-anchored (`LedgeGlassPanel -> Content -> VerticalLayoutGroup`). A deterministic `LayoutElement` + `RectTransform.sizeDelta.y` on the host is safer for small dynamic panels.
- `VerticalLayoutGroup.childControlHeight = false` can cause child `LayoutElement` heights to be ignored, leaving default rect heights and spill/overlap even when the host height is non-zero.
- If a container has its own rows `VerticalLayoutGroup`, also give the rows container an explicit `LayoutElement` preferred/min height derived from `rowHeight * rowCount`.
- Row padding counts. If a row uses top/bottom padding, either include that in the row height or make the controlled row height large enough for the padded content.
- Hidden optional buttons (e.g. replay) should be visually verified: count active button labels and inspect screenshot, not just code branch.

## Verification checklist

For each UI slice before design handoff:

- `git diff --check`
- `git status --short --branch`
- Unity compile probe (`isCompilationSuccessful=true`, `isExecutionSuccessful=true`)
- Unity console errors = 0; record warnings separately and classify whether pre-existing/tool-induced
- runtime metrics for target overlay/panel/action bounds
- real screenshot captured after the target state is shown
- screenshot inspection notes: clipping, overlap, blank placeholders, background bleed-through, action separation, readability
- re-run source reviewers if any source changed after their last verdict

## Packet wording

When sending the final design packet, include:

- source reviewers' latest verdicts
- final screenshot path(s)
- before/after screenshot if a visual fold-in was made
- exact visual questions for Claude Design (e.g. blank identity chip, underlying HUD/log visibility, recap row density)
- explicit statement that `kit-import/` and other import dirs remain unstaged/out of scope

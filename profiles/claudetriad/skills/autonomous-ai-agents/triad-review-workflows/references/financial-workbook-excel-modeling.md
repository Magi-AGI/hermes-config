# Financial workbook / Excel model update lessons

Use this reference for versioned `.xlsx` financial-model changes where workbook formulas, cached values, and visible Excel behavior matter.

## Class pattern

1. **Version, don't mutate.** Copy the latest workbook to the next semantic version and leave the source byte-identical. Hash source before/after.
2. **Read governing cards / handoffs first.** Extract explicit tab requirements, source-of-truth assumptions, sanity targets, out-of-scope items, and any rationale that must be preserved as workbook notes.
3. **Add self-contained tabs when requested.** Prefer one editable assumptions tab plus one output/model tab; clearly label yellow/input cells vs gray/derived cells.
4. **Keep inputs adjustable.** Financing values, pool sizes, dilution toggles, valuation anchors, and voting ratios should live in input cells or dropdowns; formulas should reference those cells instead of hardcoding scenario numbers.
5. **Separate economics from control.** For cap-table work, show fully diluted economic ownership and voting power in separate columns for every round. Preserve governance rationale as notes, but keep charter/license/legal mechanics out of the math unless explicitly in scope.
6. **Model approximation honestly.** If source-card sanity percentages are rounded planning shorthand, add a visible reconciliation / explicit knob rather than burying an unexplained formula fudge.

## Excel implementation notes

- Use Excel COM / `win32com.client` for workbook surgery when cached formula values matter. Run `CalculateFullRebuild()` and `SaveAs(..., FileFormat=51)`.
- `openpyxl` can inspect workbook structure, ZIP validity, formulas, and cached values, but it does not calculate formulas and can strip caches when saving. Use it read-only for checks unless deliberately rebuilding with Excel later.
- On Windows, native processes launched from Git Bash may keep `.xlsx` files locked if a verification process hangs. Before rerunning a patch that overwrites the destination, check for and terminate stale verification processes, then confirm with a rename round-trip on the workbook.
- Verify the final workbook as an `.xlsx` ZIP (`ZipFile.testzip()`), inspect `xl/workbook.xml` sheet names when needed, and hash both source and destination.
- Avoid trusting self-reported workbook edits: read back key cells after Excel recalculation and preserve an audit JSON/Markdown summary beside the workbook.

## Useful final report contents

- Output workbook path.
- Added tabs and what each tab does.
- Baseline recalc values for the source-card sanity checks.
- Source workbook unchanged hash and destination workbook hash.
- Supporting script/audit paths.
- Any modeling caveat or explicit reconciliation knob added.

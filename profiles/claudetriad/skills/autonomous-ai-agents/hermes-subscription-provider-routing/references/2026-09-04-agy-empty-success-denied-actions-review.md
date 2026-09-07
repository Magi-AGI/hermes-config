# agy SUCCESS with empty response and denied actions

Session-specific detail for the Antigravity `agy` reviewer lane.

## Lesson

An `agy` run can return JSON `status: SUCCESS` while producing an empty `response` and listing `denied_actions` such as a denied `command`/`RunCommand`. This is **not** a valid reviewer verdict, even with rc 0. Count a review only when the response contains a complete, source-grounded `TRIAD_REVIEW` block.

## Recovery pattern

1. Preserve the same `--conversation` when possible.
2. If headless command permission was denied and the review can be performed from already-collected text, rerun with a compact, self-contained **no-tool** prompt that says not to use tools/commands and includes the relevant snippets, local audit facts, hashes, and reviewer questions.
3. If the review truly needs file/tool access, either configure an explicit command allow-rule outside the live gate or mark the agy dispatch as invalid and rely on another approved reviewer only if the gate policy/user explicitly permits that.
4. Do not treat empty `response`, missing `TRIAD_REVIEW`, quota wrappers, or permission-denied metadata as approval.

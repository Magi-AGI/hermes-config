# Unity reaction-matrix inspector and tuning lessons

Session context: Inkling fire/plant tuning added a generalized reaction-driven velocity impulse matrix beside an existing concentration product matrix. The core lesson is class-level for Unity game-feel tuning with custom ScriptableObject inspectors.

## Durable lessons

1. **Custom inspectors hide new serialized fields unless updated.**
   - Adding fields to a `ScriptableObject` (`reactionImpulseMatrix`, `reactionImpulseCol4`, `reactionImpulseCol5`) was not enough for designers to see them because `AffinityGroupEditor` overrode `OnInspectorGUI()` and only drew the old product matrix.
   - When a Unity asset type has `[CustomEditor]`, every new designer-facing field must be added to that editor/drawer, not just the runtime data class.

2. **Expose the authoring surface where the concept lives.**
   - For reaction behavior, prefer per-reaction/per-pair matrix coefficients in the AffinityGroup asset so designers can tune specific reactions directly.
   - Use global SimDriver knobs (`reactionImpulseStrength`, `reactionImpulseMax`, curl/expansion/gain) as coarse defaults/guards, but avoid hiding reaction-specific game feel only in global scalars.

3. **Separate conversion speed from motion energy.**
   - Product/concentration matrices control how fast A+B changes into products.
   - Reaction impulse matrices control motion seeded by that reaction.
   - This lets fire burn through plant more slowly while producing stronger local velocity at the front.

4. **Document direction conventions in the inspector.**
   - For a pair `A×B`, the convention used here was `direction = grad(B) - grad(A)`.
   - For `A + B → C`, put the signed coefficient in row `C`; negative values invert direction.
   - Keep matrix help text generic if the editor is shared across multiple groups. Specific examples are useful during MVP tuning but should be generalized before the editor becomes a long-term content tool.

5. **Review tuning changes for clamp/saturation behavior.**
   - Increasing both local matrix coefficients and global strength multiplies total energy. In this session, coefficient `1→2` plus strength `8→14` produced roughly a 3.5× jump.
   - Reviewers should explicitly ask whether cells now frequently hit `reactionImpulseMax`; clamp-heavy behavior may be stable but can make tuning less expressive.

## Verification pattern

Use Unity MCP/Editor command smoke tests to verify both runtime and inspector-facing serialization:

- Confirm project binding before trusting Unity results:
  - `Application.productName`
  - `Application.dataPath`
  - active scene path
- Confirm editor compile:
  - `EditorUtility.scriptCompilationFailed == false`
- Confirm compute kernels still import:
  - `shader.HasKernel("InkInteractions")`
  - `shader.HasKernel("ApplyReactionImpulse")`
- Confirm asset values read back from the ScriptableObject:
  - product matrix values
  - reaction impulse matrix values
- Confirm the new fields are serialized/editor-addressable:
  - `new SerializedObject(group).FindProperty("reactionImpulseMatrix") != null`
  - same for extra `Vector4` columns
- Check Error/Assert/Exception console logs after the smoke.

## Reviewer packet focus for similar checkpoints

Ask Gemini/Codex to check:

- Does the custom inspector/drawer expose all new serialized fields?
- Are row/column labels and help text still accurate after reusing matrix drawing helpers?
- Is the tuning direction consistent with user feedback (e.g. slower conversion but stronger motion)?
- Did global defaults accidentally become the main tuning surface instead of per-reaction assets?
- Are scene/prefab serialized overrides present that would prevent new C# defaults from taking effect?
- Does the new tuning likely saturate/clamp often enough to reduce designer control?

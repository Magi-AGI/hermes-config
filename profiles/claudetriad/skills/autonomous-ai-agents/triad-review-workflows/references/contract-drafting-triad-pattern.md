# Contract Drafting Triad Pattern — QCellect/Magi RAG example

Use this reference when a user asks for a contract, SOW, engagement letter, or other high-stakes commercial/legal draft grounded in repo/wiki/source material.

## Pattern that worked

1. **Source discovery before drafting**
   - Search the explicit repo path only; do not broad-scan user home directories.
   - Read the newest product/spec/plan/sign-off artifacts, but avoid importing their filenames into the final contract if the user asks for a standalone agreement.
   - If the user says a prior contract exists but none is found in accessible repo/session/wiki sources, state that limitation and draft a standalone replacement/update rather than inventing prior terms.

2. **Claude as drafter/writer; reviewers adversarial**
   - Have Claude write the contract file.
   - Give Gemini and Codex the full draft plus a focused review packet asking for `TRIAD_REVIEW` with blocking issues, non-blocking issues, and exact redlines.
   - Treat a concrete `changes_required` from either reviewer as controlling; send a focused revision packet back to Claude rather than summarizing around it.
   - After revisions, run closure review on the current draft, not the old draft.

3. **Commercial-instruction fidelity checks**
   - Translate business phrases into contract mechanics and challenge ambiguities explicitly. Example: “paid on delivery” may mean final-package invoice on delivery, not milestone invoices payable only after acceptance.
   - Check cap language across every clause: fees, pass-through costs, hosting, AI/model usage, change orders, termination, liability, and post-engagement support.
   - Check term-cap language against tolling/dependency clauses. If the user wants an absolute three-month cap, QCellect/client delays can toll review/payment or excuse dependent criteria, but should not automatically extend the provider’s work obligation past the cap.
   - If milestones are meant to structure scope rather than billing, call them “delivery/acceptance gates” or “scope checkpoints” and use fee splits only as internal allocation for early termination/change-control math.

4. **Promotional-use/IP clauses**
   - Separate three surfaces:
     - anonymized/non-confidential demos are freely usable;
     - private investor/fundraising/sales discussions may identify the client if under confidentiality/non-disclosure obligations;
     - public use of client name/logo may require prior written approval, not unreasonably withheld/delayed.
   - Protect client confidential corpus/data while preserving the provider’s right not to disclose source code, prompts, models, architecture, pipelines, tooling, or general know-how.
   - Clarify that client gets deployment-specific configuration/content/runbooks/outputs, while provider retains background technology and reusable improvements.

5. **Acceptance criteria pitfalls**
   - Avoid impossible gates: use “the lesser of 20 reviewed documents or all pilot documents” when pilot size may be below the stated review count.
   - Avoid “provisional” criteria inside an executable agreement. Make thresholds binding defaults at signing unless changed by signed change order, or explicitly gate execution on confirming them before signing.
   - For LLM evaluation, avoid single-edge-case all-pass gates unless the business truly accepts that risk; consider percentage gates for ghost/no-decision cases.

6. **Verification before user delivery**
   - Read the final file back.
   - Search for stale contradictory phrases: monthly, old dollar amounts, “payable upon acceptance” if delivery invoicing was required, pass-through above cap, tolling past term cap, pro-rated in-progress payments, external spec/implementation-plan references.
   - Run `git diff --check` or equivalent whitespace/syntax hygiene if working in a repo.
   - Report exact file path, reviewer verdicts, and unresolved bracketed legal/business items.

## Example reviewer prompts

Ask reviewers to check:
- whether payment trigger matches the user’s business instruction;
- whether cap/term/payment/tolling clauses are internally consistent;
- whether deliverables and acceptance criteria are fully in the contract body;
- whether promotional-use language gives the provider practical investor/marketing rights while protecting confidential data;
- exact clauses/lines that need redlines.

## Example stale phrase search

Search the final draft for terms like:

```text
monthly|5,000|payable upon acceptance|pro-rated|accepted-milestone invoice|subject to Section 6 tolling|pass-through|exceed the Cap|specification|implementation plan|external specification
```

Interpret hits manually; some phrases are valid when used to say they are superseded or not required.

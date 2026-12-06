---
name: setup-verification
description: "Use when a project needs reusable runtime instructions for a user flow or an existing replay recipe needs updating."
argument-hint: "[named user flow]"
disable-model-invocation: true
---

# Set up project verification

Use `$ARGUMENTS` as the flow name. On hosts without substitution, use the caller’s text. Start with one named flow. If no flow was named, choose the smallest clearly documented flow on the primary surface and report the choice. A missing or ambiguous expected outcome blocks setup.

1. **Discover the project’s path.** Read its agent instructions, architecture or README, existing flow guide and relevant harness. Use the app’s documented entry point, existing launch and seed commands, and an expected outcome from the spec, user request or documented contract. Reuse an existing driver if it exercises the same behavior. This task edits only the verified replay recipe. Keep product source, harnesses, dependencies, CI and PR state untouched.
2. **Prove the recipe first.** Apply `/wf:verify` to the candidate recipe from your working notes. If the host cannot invoke another skill, read [the verification skill](../verify/SKILL.md) from the same trusted plugin copy and follow its steps. Check the intended revision and readiness, perform the user actions with disposable state, and check the outcome through the public surface. Keep proof outside scratch state and confirm it remains after cleanup. On `FAIL` or `BLOCKED`, report the observed behavior or missing prerequisite and leave the project guide untouched.
3. **Save the proven recipe.** Update the existing entry or flow guide in place. If there is none, use `Runtime Verification` under `Testing Strategy` in `docs/ARCHITECTURE.md`, or in `README.md` when the architecture document is absent. Use `docs/VERIFICATION.md` only when neither document exists. Keep one recipe per flow. Include the flow name, project directory and entry point, launch and readiness check, isolation and seed, replay actions, expected outcome and public readback, evidence location, and cleanup. Link commands already maintained elsewhere. Use placeholders for credentials and paths that vary per run.
4. **Check the handoff.** Read the saved entry as a fresh verifier would. Confirm it names the commands and steps that actually passed, any artifact still exists, and only the intended documentation changed. Report the link to the recipe, the tested revision, and the proof. Give the exact `/wf:verify <flow>` invocation for reuse.

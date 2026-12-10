---
name: setup-verification
description: "Use when a project needs reusable runtime instructions for a user flow or an existing replay recipe needs updating."
argument-hint: "[named user flow]"
disable-model-invocation: true
---

# Set up project verification

**Recommended model:** Claude Code `sonnet` medium · Codex `gpt-6.2-sol` medium · Copilot CLI `gpt-6.2-sol` medium · Gemini `gemini-4-hydrogen` medium. [Models and effort](../../README.md#models-and-effort)

Use `$ARGUMENTS` as the flow name. On hosts without substitution, use the caller’s text. Start with one named flow. If no flow was named, choose the smallest clearly documented flow on the primary surface and report the choice. A missing or ambiguous expected outcome blocks setup.

1. **Discover the project’s path.** Use `/wf:verify`’s recipe lookup and review the relevant harness. Use the app’s documented entry point, existing launch and seed commands, and an expected outcome from the spec, user request or documented contract. Reuse an existing driver if it exercises the same behavior. This task edits only the verified replay recipe. Keep product source, harnesses, dependencies, CI and PR state untouched.
2. **Prove the recipe first.** Pass the candidate’s exact actions and expected outcome to `/wf:verify` from your working notes so it replays the candidate even when a prior entry exists. If the host cannot invoke another skill, read [the verification skill](../verify/SKILL.md) from the same trusted plugin copy and follow its steps. Check the intended revision and readiness, perform the user actions with disposable state, and check the outcome through the public surface. Keep proof outside scratch state and confirm it remains after cleanup. On `FAIL` or `BLOCKED`, report the observed behavior or missing prerequisite and leave the project guide untouched.
3. **Save the proven recipe.** Update the existing entry or flow guide in place. If its location is not discoverable by `/wf:verify`, add a single link from `docs/ARCHITECTURE.md` or `README.md`. Before editing, resolve each destination (or its nearest existing parent) and confirm it stays inside the project and is a Markdown documentation path. If a guide resolves outside the project, use a project-contained destination instead. If there is none, use `Runtime Verification` under `Testing Strategy` in `docs/ARCHITECTURE.md`, or in `README.md` when the architecture document is absent. Use `docs/VERIFICATION.md` only when neither document exists. Keep one short recipe per flow using the exact commands and checkpoints that passed. Include the flow name, project directory and entry point, launch and readiness check, isolation and seed, replay actions, expected outcome and public readback, evidence location, and cleanup. Link maintained commands and helpers. Keep any shell snippets limited to the proven steps. Use placeholders for credentials and paths that vary per run.
4. **Check the handoff.** Read the saved entry as a fresh verifier would. Confirm it names the commands and steps that actually passed, any artifact still exists, and only the intended documentation changed. Report the link to the recipe, the tested revision, and the proof. Give the exact `/wf:verify <flow>` invocation for reuse.

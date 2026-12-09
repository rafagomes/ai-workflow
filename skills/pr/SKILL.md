---
name: pr
description: "Push the current branch and open a pull request with gh (commits must already exist). Use when the user says 'open a PR', 'push this up for review', 'ship this branch', or 'create a draft PR'. Opens a draft, has the fresh-context wf:reviewer review it, fixes HIGH/MED findings (max 2 rounds), then marks it ready on PASS. Never merges."
argument-hint: "[--draft] [--no-review]"
---
Open a pull request for the current branch. Commits must already exist (from `/wf:commit`, `/wf:feature`, `/wf:fix`, or by hand).

**Recommended model:** Claude Code `sonnet` medium · Codex `gpt-6.2-sol` medium · Copilot CLI `gemini-4-neon` medium · Gemini `gemini-4-hydrogen` medium. Use the independent review and security rows for the corresponding gates. [Models and effort](../../README.md#models-and-effort)

Default flow: open as a draft, have a fresh-context reviewer review the branch, fix HIGH/MED findings in a bounded loop, then mark the PR ready on a pass. This is the writer/reviewer rule in your global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md): a reviewer with cold context sees the branch before it becomes review-ready.

## Parse Arguments

`$ARGUMENTS` (in hosts that do not substitute it, e.g. Codex, the text the user wrote after the skill name) may contain:
- **`--draft`** — leave the PR a draft even after the review passes. The review still runs; only the final `gh pr ready` is skipped.
- **`--no-review`** — reuse a passing fresh-context verdict for the same repository, base, branch and `REVIEWED_AT` SHA, or skip review for the prose-only exception below. Reuse only direct reviewer output, trusted run state or a review the maintainer explicitly verifies. Use the draft and ready steps with that SHA. Missing provenance or required acceptance evidence means run a fresh review. The other case is the allow-list in your global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md) → **Review**, repeated here so the skill is self-contained (update both together): the whole diff is a typo, spelling or formatting fix in prose, or a changelog entry or project-version bump. Text that instructs an agent — a skill, an agent definition, a `CLAUDE.md`, a prompt — is behaviour and never qualifies; neither does a revert, a file move, or a dependency bump. When unsure, review. Small or urgent is not a reason to skip. State it in the PR body as `Review: skipped — <reason>`.
- **No flags** — the default flow.

## Guardrails

- **Don't force-push without explicit confirmation, and never to the trunk branch.** Force-pushing rewrites history under everyone who has pulled it; surface the risk and confirm first.
- **Don't merge, request reviewers, add labels or milestones, or close issues.** Those depend on team conventions this skill doesn't have. The body or commits may reference an issue (`Closes #N`), but closing is the user's decision.
- **No Claude / Anthropic co-author tags in the PR body.** Co-authorship belongs on commits, not repeated in the description.
- **A dirty working tree stops the skill**; point the user at `/wf:commit`. Mixing uncommitted work in obscures what the PR contains. The only commits this skill makes are review fixes in step 9, staging just the files it fixed.

## Steps

1. **Check preconditions** (in parallel where possible).
   - `gh auth status` — if it fails, stop and print the manual `git push` plus the proposed title and body.
   - Look up open PRs for the branch in `<repo>`. Reuse only a PR with the expected base and exact source branch and `headRepository.nameWithOwner`. Check scope and upstream before any push or draft transition. When resuming a review flow for a ready PR, return it to draft before pushing new commits or starting review.
   - Resolve the trunk branch once as `<base>`: `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`, falling back to `git symbolic-ref --short refs/remotes/origin/HEAD` (strip `origin/`). Run `git fetch origin <base>` and use `origin/<base>` in every range below. Resolve `<repo>` using `gh repo view --json url --jq '.url | sub("^https://"; "")'` and `<head-repo>` using `gh repo view "$(git remote get-url --push origin)" --json nameWithOwner --jq .nameWithOwner`. Require the `origin` fetch URL to resolve to `<repo>` with `gh repo view` before using `origin/<base>` for review. A fork can be the `origin` push URL. Stop if the fetch repository differs.
   - `git status` and `git rev-parse --abbrev-ref HEAD`.
   - **Dirty tree:** stop — *"Working tree has uncommitted changes. Run `/wf:commit` first, then re-run `/wf:pr`."*
   - **On `<base>`:** stop — *"You're on `<base>`. Create a feature branch first."*
   - **Branch name off the convention** (`feat|fix|refactor|docs|chore|test|perf|build|ci|security/<slug>`, see **Trunk-Based Workflow** in your global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md)): warn and offer to rename before pushing.
   - **Size.** Measure the added hand-written source:
     the committed branch, `git diff --numstat origin/<base>...HEAD`, with the same exclusions as `/wf:feature` step 5 (Size gate: tests, lockfiles, generated files and pure moves out). Sum the first column and count the files. Past roughly 1,000 added lines or ~40 changed files, decide whether it is one concern. One concern: carry on, say in your report how large it is and why it stays together, and add that line to the PR body. More than one: warn, suggest the split, and proceed only if the user confirms. Never split one concern to get under the number.

2. **Gather the range:** `git log origin/<base>..HEAD --oneline`, `git diff origin/<base>...HEAD --stat`, and the full diff when drafting. Empty range: stop, nothing to PR. Read every commit and the whole diff — the summary describes the branch, not the tip commit.

3. **Check upstream state:** `git rev-parse --abbrev-ref --symbolic-full-name @{u}` and `git status -sb`.
   - No upstream: `git push -u origin <branch>`.
   - Ahead: `git push origin <branch>`.
   - Behind or diverged: stop; don't pull, rebase or force-push. Tell the user.
   - Up to date: proceed.

4. **Title** — under 70 characters, imperative, **no type prefix** (that belongs in commit messages), describing the outcome. Good: `Add rate limiting to auth endpoints`. Bad: `feat: added rate limiter middleware with token bucket algorithm`.

5. **Body** — these sections in order; delete any that has nothing to say:

   ```markdown
   ## Summary
   - <1-3 bullets on what changed and why>

   ## Test plan
   - <observed user outcome and evidence link, or blocker, when applicable>
   - <tested revision, starting state, replay steps, and expected result>
   - <relevant local commands and results>

   ## Spec
   <link to the matching spec (scan docs/specs/, specs/, the feature dir)>

   ## Risk
   <`T1 — <one-line why>`; tiers are defined in your global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md) → **Risk tiers**.
   Always required; `T0 — <reason>` when --no-review skipped the review>

   ## Review
   <only with --no-review: `Review: skipped — <reason>`>

   ## Security checklist
   <only if the diff touches a security trigger (global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md) → **Security triggers**)>
   - [ ] Inputs validated at system boundary
   - [ ] No secrets or credentials in code/logs
   - [ ] Auth/authz checks unchanged or reviewed
   - [ ] External API calls use timeouts and error handling
   - [ ] <checks specific to what changed>
   ```

   Lead the test plan with the deliverable and what to inspect. Carry forward the writer’s proof when it matches the committed tree and tested inputs. Record the commit it covers. If you cannot establish that match, replay on the committed revision. Report blockers in the plan. Link any existing issue. When authorized to update it, add the outcome and a link to the PR evidence there so it stays discoverable.

6. **Present the draft** and wait for approval; revise on edits and re-present.
   ```
   Title: <title>
   Base:  <base>
   Head:  <branch>
   Flow:  draft → verified review → ready   (or: draft-only [--draft] / direct for the prose-only exception)

   Body:
   <full body>
   ```

7. **Create the PR** with a HEREDOC body:
   ```
   gh pr create --repo <repo> --base <base> --head <head> --title "<title>" [--draft] --body "$(cat <<'EOF'
   <body>
   EOF
   )"
   ```
   For `<head>`, pass the branch name for the same repository or `owner:branch` for a fork supported by `gh`. Confirm the selected source before proceeding. Open as a draft while review or a reused verdict still needs to clear step 10. The prose-only `--no-review` exception opens ready unless `--draft` was requested.

8. **Review.** With `--no-review`, either process the reused verdict in step 9 or skip to the report for the prose-only exception. You are the writer and never review your own work; an in-session review skill runs in your context and does not count. Dispatch the reviewer agent with cold context at the current PR head. It runs in your working tree, so require a clean tree at that SHA, or use a clean detached checkout at the exact SHA if the remote moved. Use the Independent review row in the model table. In Claude Code dispatch `wf:reviewer`. In Codex use `wf-reviewer` only when its resolved definition comes from the trusted installation and matches the loaded plugin’s reviewer instructions. In Copilot CLI, Gemini CLI, Antigravity, or when the role is unavailable or its provenance is uncertain, give a fresh general-purpose agent using trusted host configuration (in Antigravity, `invoke_subagent`; in Gemini CLI, a fresh subagent or separate `gemini` session) the full body of the loaded plugin’s [reviewer instructions](../../agents/reviewer.md). Set the role model and effort (or thinking level, e.g. `gemini-4-carbon` high, or `gemini-4-neon` xhigh when Carbon is unavailable) explicitly where supported. Provide the fields below and require the same verdict format on every host. If no fresh agent or separate review session is available, leave the PR in draft and report the blocker. The Claude Code dispatch:

   ```
   Agent(
     subagent_type: "wf:reviewer",
     description: "Review PR branch",
     prompt: "Base: <base>\nSpec: <spec-path, or 'none'>\nRisk: <tier from the body>\nVerify: <project commands relevant to the diff and affected callers>\nAcceptance: <decisive runtime scenario from the approved spec or task request, or 'none'>\nAcceptance evidence: <outcome, proof and tested SHA from the PR test plan, or blocker>\nAcceptance guide: <absolute path to the loaded wf plugin's skills/verify/SKILL.md, when applicable>"
   )
   ```

   Take the `Verify` commands from the project's agent instructions (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md` or `.github/copilot-instructions.md`, as applicable), `Makefile` or package scripts; pass `none` if there are none. It returns `VERDICT` (`PASS` or `FIX_REQUIRED`), `REVIEWED_AT` (the sha it read), `RISK` (the tier it assesses from the diff; reported only there, never as a finding), `CHECKS`, `ACCEPTANCE`, `FINDINGS` (`HIGH` / `MED` / `LOW`) and `SUMMARY`.

9. **Process the verdict and fix.** Record the verdict with its `REVIEWED_AT` sha as a PR comment (`gh pr comment <url> --body …`), never as `gh pr review --approve`. Keep the LOW findings of every round: they are not fixed and a re-review does not repeat them, so the final comment and report list all of them.
   - Before acting on a verdict, run `bash <loaded-pr-skill-dir>/scripts/ready.sh check <repo> <number> <base> <head-repo> <branch> <REVIEWED_AT>` (script location in step 10). A scope or lookup error keeps the PR from advancing. On a missing or stale SHA, wait for the PR head to match its source branch tip, then run one full review on that revision without spending a fix round. If the head changes again or the head lookup fails, leave the PR in draft and report the blocker. Before writing fixes on a moved branch, require a clean checkout that can fast-forward to that head.
   - A passing verdict advances only with `ACCEPTANCE: PASS` and inspectable proof in the test plan for a required scenario, or `N/A` when none applies. If a reviewer replay supplied fresher proof, verify that it is accessible and update the test plan before marking ready. Leave blocked or missing required acceptance in draft and report the prerequisite.
   - `PASS`, and no LOW finding in any round: `Review: PASS`; go to step 10.
   - `PASS`, with LOW findings from this or an earlier round: `Review: PASS_WITH_NITS`; list them all in the final report; go to step 10.
   - `FIX_REQUIRED`: change only what the listed HIGH/MED items require, including the callers, docs and tests the fix needs (LOW items are listed, never fixed in a fix cycle), each fix with a test that fails without it where the project's suite can test it (otherwise say how it was verified). Rerun the checks relevant to the fixes and affected callers, replay affected scenarios with `/wf:verify`, and commit (conventional message) and push. Update the PR test plan for the new SHA before you re-dispatch with `Previous findings: <list>` and `Reviewed at: <the REVIEWED_AT sha of the latest verdict>`. A narrow re-review reads the fix commits. Anything they broke blocks as usual, and a defect that was already there blocks only when HIGH.

   At most 2 fix cycles. If cycle 2 still returns `FIX_REQUIRED`, record `Review: NEEDS_HUMAN — <count> HIGH/MED unresolved after 2 cycles` (add `Spec ambiguity suspected at <spec-path>` if one finding category recurred), leave the PR a draft, and stop looping. `PASS_WITH_NITS` and `NEEDS_HUMAN` are this skill's labels, not reviewer verdicts. A `PASS` applies to its recorded commit.

10. **Ready transition.**
    - If the diff touches a security trigger (the list in your global agent instructions or the plugin’s [shared conventions](../../dotfiles/CLAUDE.md) → **Security triggers**; the security subset of T2), dispatch a separate fresh agent using the Security row. Use the host’s security review command when available, otherwise have the agent examine the changed trust boundaries and affected callers and return severity, evidence, location and reviewed SHA. Run the security review at the SHA reported by the reviewer. A changed head returns to step 9. If the applicable gate cannot verify that revision, leave the PR in draft. A HIGH or MED finding keeps the PR in draft: fix it under the fix-cycle rules of step 9, commit and push, then re-dispatch the reviewer as step 9's narrow re-review, with the security findings in `Previous findings`, and repeat the fresh security gate on the new commits. These fixes draw on the same budget as step 9 — 2 fix cycles per PR in total, not 2 more. With no cycle left, or a HIGH/MED security finding still open after the last one, record `Review: NEEDS_HUMAN — security finding unresolved`, leave the PR a draft and stop. List LOW findings in the report.
    - With a passing verdict and applicable security gate clear for the same SHA, and no `--draft`, run `bash <loaded-pr-skill-dir>/scripts/ready.sh ready <repo> <number> <base> <head-repo> <branch> <REVIEWED_AT>`. Resolve the script relative to this loaded `SKILL.md` (in Claude Code, `${CLAUDE_PLUGIN_ROOT}/skills/pr/scripts/ready.sh`; in Gemini CLI, `${GEMINI_EXTENSION_PATH}/skills/pr/scripts/ready.sh`; in Antigravity, `${PLUGIN_ROOT}/skills/pr/scripts/ready.sh` when available). Exit 3 means the head changed: follow step 9’s fresh-review path and rerun the gate when applicable. Any other nonzero exit blocks readiness. Report the observed GitHub state.
    - `--draft`: leave it a draft and report the passing verdict.
    - `NEEDS_HUMAN`: leave it a draft and report the unresolved items.
    - The prose-only `--no-review` exception takes its final state from step 7. A reused verdict follows the same exact-SHA readiness check as a new verdict.

11. **Report** the observed deliverable and evidence or blocker first. Include the PR URL, its draft/ready state, its tier (the higher of the declared and the reviewer's `RISK`; if the reviewer's is higher, update the body's `## Risk` section with `gh pr edit`), and the review outcome (`PASS`, `PASS_WITH_NITS` with the nits, or `NEEDS_HUMAN` with the unresolved items). If a check left the tree dirty, say so. Then add this reminder without running it:

    *"After merge: `git checkout <base> && git pull --ff-only && git push origin --delete <branch>; git branch -D <branch>` (only once the PR shows MERGED; the remote delete is a no-op if GitHub already deleted it), plus `git worktree remove <path>` if you used a worktree. Never reuse a merged branch."*

    For a T2 PR, also state **"T2: a human merges"**. This skill never merges; the line tells the user the PR is not covered by a blanket merge authorization.

The skill ends here.

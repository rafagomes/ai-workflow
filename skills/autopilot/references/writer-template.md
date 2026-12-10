# Writer prompt template

```
## Project context
<your 3–5 line summary, including the test strategy>

## Commands
<exact lint / typecheck / test / build commands>

## Your task
Phase: <phase>   Task: <task>   Issue: <#N or none>
Spec: <path> — read it first, in full, plus: <architecture / threat-model / referenced specs>
Files to create or modify: <list> — do not touch anything else unless strictly necessary
Test layers: <from the roadmap task>
Repo: <repo>   Base: origin/<base> (run `git fetch origin` first)   Branch: <the branch name from step 4> — verify the branch already prepared by the coordinator, or create/check it out inside your assigned worktree

## Instructions
1. Confirm you are in your worktree and on the branch above before changing anything.
2. Implement exactly what the spec says. Record any judgement call in the PR body.
3. Cover each spec criterion at the smallest reliable layer or with runtime acceptance evidence. Extend existing cases where they catch the regression. Add CI coverage only for a distinct regression that can run quickly and deterministically. Vary the test data in whatever the code depends on (sizes, lengths, order, scale); uniform fixtures hide bugs. Before the PR, remove or break the behaviour each new test covers and see the test fail; a test that still passes is rewritten.
4. For observable behavior, run `/wf:verify` and capture inspectable proof. Use `/wf:verify-design` for Paper-backed work. Run the smallest reliable set of local checks for the change and affected callers, widening as needed for shared changes or uncertain impact. Fix and replay confirmed failures before opening a PR. Never use `--no-verify`.
5. Commit with conventional messages, split by logical concern. Push. Open a draft PR in <repo> against <base> (PR title: imperative, no type prefix, under 70 characters) with: summary, spec link, `Closes #<N>` if there is an issue, a `## Risk` section (`T1 — <why>`, the tier from **Risk tiers** in your global agent instructions or the plugin’s [shared conventions](../../../dotfiles/CLAUDE.md), T2 if the diff touches any of its triggers), a security checklist when the change touches a security trigger (**Security triggers** in your global agent instructions or the plugin’s [shared conventions](../../../dotfiles/CLAUDE.md)), and a test plan that leads with the deliverable, inspectable evidence or blocker, and tested SHA. Record expected and observed outcomes, replay steps, and relevant checks. Confirm the evidence matches the committed tree and tested inputs, or refresh it on the committed revision.
6. Do not merge, force-push, or touch <base>.
7. Report the observed deliverable and evidence or blocker first, then branch, PR URL, and the command and result for each check.

You may be resumed with review findings to fix — keep your context. Then change only what the findings require, including the callers, docs and tests the fix needs, each fix with a test that fails without it where the project's suite can test it (otherwise say how it was verified), and rerun affected checks and use `/wf:verify` for affected scenarios, push, and update the PR test plan for the new SHA; no other clean-up in that round.
```

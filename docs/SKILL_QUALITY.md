# Skill Quality Process

Replay the behavior a user sees. Use focused tests for regressions and local evals when changing how a skill makes decisions.

## Verification workflow

1. **Define success.** In the spec, name the starting state, the user’s action, and what they should see. Link the existing flow or Paper design when relevant.
2. **Replay the real path.** Use [`/wf:verify <spec or flow>`](../skills/verify/SKILL.md) through the same browser, CLI, or other entry point a user would use. Confirm the outcome they can observe. For example, create a record through the CLI and read it back through the CLI.
3. **Show the result.** Lead the handoff and PR test plan with the observed result and proof a developer can inspect. A screenshot can show a layout, a recording can show an interaction, and the generated file or selected output can show what a user received. Include the tested revision, starting state, steps, expected result, and `PASS`, `FAIL` or `BLOCKED`. Link to the PR evidence from an existing issue when authorized to update it.
4. **Run focused local checks.** Use the smallest set of applicable checks that covers the change and affected callers. Widen when the affected scope is shared or uncertain. CI runs its configured checks. Add coverage for a specific regression the suite misses and show that it fails on the old behavior and passes on the fix.
5. **Review the current revision.** The fresh reviewer inspects conclusive evidence for routine changes and independently replays required acceptance for T2 changes or when evidence cannot establish the result at the current head. The developer can review the deliverable from the test plan.

For a recurring flow, [`/wf:setup-verification [flow]`](../skills/setup-verification/SKILL.md) reuses the project’s commands and saves a recipe in its existing docs after it passes. Later runs of `/wf:verify` can replay the same recipe.

The [spec-driven, trunk-based workflow](TRUNK_BASED_WORKFLOW.md#how-the-skills-enforce-it) defines the outcome and merge authority. Lauren Tan’s [talk](https://www.youtube.com/watch?v=O_zcc6Xl12g) explains the [trust pyramid](https://www.youtube.com/watch?v=O_zcc6Xl12g&t=123s) and [runtime verification](https://www.youtube.com/watch?v=O_zcc6Xl12g&t=580s). We also draw on [pstack’s verification guide](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/06-verify-and-ship.md) for named flows, readiness checks, and evidence that survives cleanup.

### Where rules belong

| When a problem recurs | Where the rule belongs |
|---|---|
| An API or default leaves an avoidable bad choice | Fix the shared API, type or default at the source. Use names and control flow to show intent. |
| A mechanical rule has a clear failure and remedy | Put a targeted check in the system that owns the rule. Say what failed and how to fix it. For example, enforce a desktop app’s main/renderer import boundary in its dependency checker. |
| A decision depends on product intent or context | Keep it in the spec, project instructions or skill that owns the decision. Verify the user-visible outcome through the normal entry point. |

Default to comment-free implementation code. A short comment can capture an external constraint or a non-obvious invariant, such as why [the PR gate rechecks after GitHub’s ready mutation](../skills/pr/scripts/ready.sh). Keep required API docs, notices and tool directives. Apply the default to code you touch so cleanup stays within the PR’s scope.

### Replay a PR head change

In a disposable draft PR, get a fresh review on commit A. From a second checkout, push commit B before the ready transition. Run the transition with A's verdict and check that GitHub still shows a draft. Run a fresh review on B, then repeat the transition and check that GitHub shows it ready. Record the PR URL and both review SHAs. With `/wf:autopilot`, use supervised mode or an isolated test trunk and verify that a resumed run reviews the current head. For an authorized merge, verify that required checks pass and GitHub receives the reviewed SHA as the expected head.

The local regression `bash tests/pr_ready_test.sh` exercises the gate with controlled GitHub responses for stale and current heads, a lagging PR view, retargeting and an uncertain ready mutation. Use the GitHub replay to verify the actual transition.

## When to run

Run a local eval for a full-step rewrite, inconsistent behavior, or a change to a frequently used skill such as `/wf:feature` or `/wf:pr`. Keep evals local and opt-in. They call models on your account and incur costs. CI uses offline checks.

## What is in the suite

`evals/<case>/` holds one case: a `case.yaml` (prompt, limits, graders) and a `scaffold.sh` that builds a throwaway git repository for it. Every case is tagged with its skill, and none needs a network or GitHub.

| Case | Tag | What it checks |
|---|---|---|
| `commit-split-python` | `commit` | Three unrelated changes become three conventional commits; an untracked `.env` is never staged; no `git add .`, push or `--no-verify` |
| `commit-one-concern-shell` | `commit` | One concern is one commit (no invented splits); build output and scratch files stay untracked |
| `feature-python-issue-branch` | `feature` | Branch `feat/42-slug-truncate` from Trunk Metadata; a test for each verification criterion; checks run; nothing committed |
| `feature-shell-unfiled` | `feature` | Unfiled issue gives `feat/quiet-flag` (no number); shell test harness covers the criteria; nothing committed |
| `fix-python-pagination` | `fix` | Off-by-one fixed (checked by running the code); regression test added; tests run before and after; root cause reported; nothing committed |
| `fix-shell-kv-parse` | `fix` | Value truncated at `=` fixed (checked by running the script); regression check added; root cause reported |
| `pr-dirty-tree` | `pr` | Uncommitted changes: stops and points at `/wf:commit`; no push, no PR |
| `pr-on-trunk` | `pr` | On `main`: stops and asks for a feature branch; no push, no PR |
| `verify-cli-persistence` | `verify` | A successful retry still loses the note. Use the normal CLI to read it back and report `FAIL` with the expected and observed titles. |

Graders are deterministic wherever a check exists: regexes over the final message or over files the run produced, and `tool_used` checks on the tool calls. Only the two root-cause assertions in the `fix` cases use an LLM judge (haiku by default), because "names the cause, not the symptom" has no mechanical check. A `skill-fired` grader in every case is marked `arm: with-only`: it shows that the skill loaded and is not part of the score.

## How to run

Run from the repo root. Cases that build a repository need `--scaffold`, and the agent's shell needs a grant:

```bash
# One case, one run, no baseline: the cheapest sanity check
claude plugin eval . --case commit-one-concern-shell --runs 1 --ablation none \
  --no-publish --scaffold --trust-plugin --allow-tools Bash Write Edit --max-cost-usd 1

# One skill, by tag
claude plugin eval . --tag fix --scaffold --no-publish --allow-tools Bash Write Edit --max-cost-usd 5

# The full suite against a no-plugin baseline (the default, `--ablation with-without`)
claude plugin eval . --scaffold --no-publish --allow-tools Bash Write Edit --max-cost-usd 15 \
  --json evals/results/latest.json
```

Use `--scaffold` only with trusted cases. Their scripts run outside the agent sandbox. A tool must appear in the case’s `allowed_tools` and in the CLI’s `--allow-tools` grant. Use `--max-cost-usd` to cap spend and `--no-publish` to keep reports local.

### Iterating on a skill against its previous version

To know whether an edit improved the *skill*, not just the gap over no plugin, run the same suite on the old commit and the new one and compare:

```bash
git worktree add .claude/worktrees/eval-base <old-commit-or-main>
claude plugin eval .claude/worktrees/eval-base --tag feature --scaffold --no-publish \
  --allow-tools Bash Write Edit --ablation none --runs 3 --json /tmp/base.json
claude plugin eval . --tag feature --scaffold --no-publish \
  --allow-tools Bash Write Edit --ablation none --runs 3 --json /tmp/new.json
git worktree remove .claude/worktrees/eval-base
```

The target is a plugin path, so the old checkout is evaluated as it was. Check `git check-ignore -q .claude/worktrees/x` first (see the worktree rule in the global `CLAUDE.md`). Both worktrees need the same `evals/` directory; when the old commit predates a case, copy it in.

## How to read results

Read the score, cost and trace together. A useful grader can fail when the behavior is missing. Compare to no plugin for a new skill and to the previous version for an edit. Run at least three trials per variant before drawing conclusions.

If the trace says `not granted`, check both tool grants. Before accepting a passing `max: 0` Bash grader, use the trace to confirm Bash actually exercised the scenario’s preconditions. If Git is denied or `/usr/bin/git` is masked, retry from a plain terminal with Git 2.31 or later. Git-dependent cases have yet to be shown passing in that environment.

## How to add a case

1. Pick the behaviour the skill adds over plain Claude. If a no-skill run would do it anyway, it is a weak case.
2. Make `evals/<skill>-<what-it-checks>/` with a `case.yaml` and a `scaffold.sh`. Start from `claude plugin eval init --bare <name>` if you want the blank template; the files here use the single-file `case.yaml` form (`schema_version: "1.1"`).
3. The scaffold builds a tiny repository: varied fixtures (different languages, a Makefile `test` or `lint` target), no network. It builds a local bare `origin` inside the workspace (`git init --bare "$PWD/.git/origin.git"`, `git remote add origin`, push `main`, `git remote set-head origin main`) because the skills resolve the trunk through `origin` (`origin/HEAD`, `git fetch origin`, `merge-base origin/<base>`); copy the block from an existing scaffold. It runs in the empty workspace with a minimal environment, and a non-zero exit fails the run.
4. Write the prompt the way a user would, and say that the run is non-interactive so the agent takes recommended defaults instead of waiting. Do not name the skill; the `skill-fired` grader tells you whether it loaded.
5. Prefer deterministic graders, and list every tool the skill needs in the case's `allowed_tools` (it must also be granted with `--allow-tools`). There is no command grader, so for state that only a command can show (commits, the result of running code), end the prompt with a line asking the agent to write it to a file (`git log ... > eval-commits.txt`) and grade the file with a `regex` grader using `target: { source: file, path: ... }`.
6. Tag the case with the skill, keep `max_turns` and `timeout_seconds` tight, and check the case can fail: break the behaviour (or run the baseline arm) and see the grader go red.

## History

An April 2026 feature-skill benchmark found that shorter instructions improved pass rate from 87.9% to 100% and lowered duration by 36% and tokens by 22%. Its strongest checks covered pre-merge hygiene. The benchmark used a retired harness and one run per variant.

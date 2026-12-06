# Skill Quality Process

> How skills in this repo are tested and refined: with measurements, not vibes.

Skills compound: a small improvement that fires hundreds of times per week is worth more than a big improvement that fires once. That also means a small *regression* compounds. For the skills that matter, we measure before we ship.

The measuring tool is Claude Code's built-in `claude plugin eval`. The cases live in [`evals/`](../evals/) and run against the working tree.

> **Evals are local and opt-in. They are never run in CI.** Every run calls a model on the developer's own account and costs money, and this project's pipeline uses nothing paid. Do not add `claude plugin eval` to a workflow in `.github/`.

---

## Verification workflow

[Our spec-driven, trunk-based workflow](TRUNK_BASED_WORKFLOW.md#how-the-skills-enforce-it) defines the outcome and who can ship it. Lauren Tan’s [*All Code Is Slop (Except Mine)*](https://www.youtube.com/watch?v=O_zcc6Xl12g) explains how to make that workflow more trustworthy. The [trust pyramid](https://www.youtube.com/watch?v=O_zcc6Xl12g&t=123s) favors safer defaults and deterministic checks. The [runtime verification chapter](https://www.youtube.com/watch?v=O_zcc6Xl12g&t=580s) shows how shared flow names and a reusable driver let agents exercise the running app.

1. **Specify the outcome.** For a changed, user-observable path, name what a person does, the starting data or state, and what they should observe. Link the existing flow or Paper reference where applicable.
2. **Run the real path.** Use [`/wf:verify <spec or flow>`](../skills/verify/SKILL.md) to check the target, replay the decisive scenario through the user’s entry point, and report `PASS`, `FAIL` or `BLOCKED` with the observed outcome. Link the result from the PR test plan.
3. **Replay independently.** The fresh reviewer uses the test plan to replay the decisive scenario for the commit under review. For a blocked replay, record what could be verified and what the maintainer still needs to validate.
4. **Keep CI selective.** Reuse fixtures and existing checks. Add a case only when it catches a specific regression the suite misses. Make it fail against the old behavior and pass against the fix. Put it in CI only if it is fast, deterministic and runnable with the repo's CI setup. Use local, opt-in evals to measure changes to agent judgment.

Use [`/wf:setup-verification [flow]`](../skills/setup-verification/SKILL.md) to discover the project’s existing commands, replay one flow, and record its proven recipe. It updates the project’s existing guide or a discoverable architecture or README entry, and verifies that the destination belongs to the project. `/wf:verify` reads the recipe on later runs.

The readiness check, reuse of project flow maps, and preservation of evidence through cleanup draw on [pstack’s verification guide](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/06-verify-and-ship.md). For a pilot, use ten comparable PRs and record time from draft to ready, fix rounds and repeated findings.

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

Not for every skill change. A run costs real money and a few minutes, so we reserve it for:

- **Workhorse skills**: `/wf:commit`, `/wf:feature`, `/wf:fix`, `/wf:pr`. They fire constantly and regressions compound fast.
- **Structural rewrites**: any change that drops, adds or reorders a full step.
- **Skills under suspicion**: if a skill "feels" slow or inconsistent, measure before tuning.

Description tweaks, typo fixes and example additions skip it. Use judgment.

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

Flags that matter:

- `--scaffold` runs each case's `scaffold.sh` as you, outside the agent's sandbox. Pass it only for cases you or this repo's maintainers wrote.
- A tool needs two things: it must be in the case's `allowed_tools` and be granted with `--allow-tools`. The cases list `Bash` (and `Write`, `Edit` for `feature` and `fix`); `--allow-tools Bash Write Edit` is the other half. Without either half the tool is silently removed and the run only fails its graders (the CLI says `not granted` in its progress output). The agent's shell runs in Claude Code's OS sandbox, confined to the run's workspace.
- `--runs N` overrides the per-case run count (default 3). One run is a smoke test; use 3 or more before calling a result real.
- `--max-cost-usd` is a hard ceiling. Set it every time.
- `--no-publish` keeps the HTML report local.
- `--threshold 0.8` makes the exit code non-zero below that score (default 1.0).
- `--judge-model` changes the LLM judge; `--model` changes the model under test.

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

Each case prints a score (the weighted fraction of graders that passed, averaged over runs), the cost, and one line per grader. With the baseline arm on, the report also shows the score of the no-plugin run and the delta.

- **A grader that passes in both arms measures Claude, not the skill.** Keep it only as a guard against regression; the value of the suite is in the graders where the plugin arm passes and the baseline does not.
- **A grader that fails in both arms is probably a bad grader.** Read the trace before blaming the skill.
- **Read the transcript, not only the number.** The HTML report links each run's trace. Numbers miss style: whether the commit plan was sensible, whether the root-cause sentence was true.
- **One run is noise.** Before shipping a change on the strength of a delta, rerun with `--runs 3` or more.
- If the progress output says a tool was `not granted`, or a `tool_used` grader with `max: 0` passes with `Bash called 0x`, the tool never ran: check both halves of the grant (above). The graders that guard against a forbidden command only mean something when `Bash` really ran.
- **`permission denied: git` is a known, unresolved problem.** Recognise it by `permission denied: git` (or `permission denied: /usr/bin/git`) in the trace, `/usr/bin/git` showing as a character device (`crw-rw-rw- nobody nobody 1,3`, a `/dev/null` mask) when the agent lists it, and every git-based grader failing or throwing `does not exist`, even with `Bash` granted both ways. It was observed when `claude plugin eval` was started from inside an agent session. The git-dependent cases (`commit`, `feature`, `fix`, and the `pr` stops in substance) have **not yet been shown to pass** from a plain terminal; only the non-git parts were exercised. Run one from a plain terminal first and check `git --version` there (2.31 or later is required):
  `claude plugin eval . --case commit-one-concern-shell --runs 1 --ablation none --no-publish --scaffold --trust-plugin --allow-tools Bash Write Edit --max-cost-usd 1`
- A `grader threw ... does not exist` line means the run never produced the file the grader reads: usually a tool was not granted, or the agent stopped early. Look at the trace.

## How to add a case

1. Pick the behaviour the skill adds over plain Claude. If a no-skill run would do it anyway, it is a weak case.
2. Make `evals/<skill>-<what-it-checks>/` with a `case.yaml` and a `scaffold.sh`. Start from `claude plugin eval init --bare <name>` if you want the blank template; the files here use the single-file `case.yaml` form (`schema_version: "1.1"`).
3. The scaffold builds a tiny repository: varied fixtures (different languages, a Makefile `test` or `lint` target), no network. It builds a local bare `origin` inside the workspace (`git init --bare "$PWD/.git/origin.git"`, `git remote add origin`, push `main`, `git remote set-head origin main`) because the skills resolve the trunk through `origin` (`origin/HEAD`, `git fetch origin`, `merge-base origin/<base>`); copy the block from an existing scaffold. It runs in the empty workspace with a minimal environment, and a non-zero exit fails the run.
4. Write the prompt the way a user would, and say that the run is non-interactive so the agent takes recommended defaults instead of waiting. Do not name the skill; the `skill-fired` grader tells you whether it loaded.
5. Prefer deterministic graders, and list every tool the skill needs in the case's `allowed_tools` (it must also be granted with `--allow-tools`). There is no command grader, so for state that only a command can show (commits, the result of running code), end the prompt with a line asking the agent to write it to a file (`git log ... > eval-commits.txt`) and grade the file with a `regex` grader using `target: { source: file, path: ... }`.
6. Tag the case with the skill, keep `max_turns` and `timeout_seconds` tight, and check the case can fail: break the behaviour (or run the baseline arm) and see the grader go red.

## Principles we settled on

- **A/B against the right baseline.** For new skills, the baseline is plain Claude with no skill. For iterations, the baseline is the prior version: we want to know if we improved *the skill*, not re-measure the gap over baseline.
- **Measure what actually discriminates.** Most assertions pass for both variants. The few that do not are where the skill's value lives. Double down on those; trim prose that moves no needle.
- **Cost is a dimension, not just a footnote.** A skill that adds 30% tokens for no correctness lift is a tax. A skill that saves 36% duration *while* lifting correctness is a bargain.
- **Qualitative review is not optional.** The grader said two versions tied on correctness; reading the transcripts showed one had found a real bug and the other had not. Automation told half the story.
- **Single-seed findings are directional, not definitive.** For skills we care about, n of 3 or more per cell is the bar before calling a change shipped.

## History

The first benchmark (April 2026) was on `/wf:feature`, then called `/feature`, with a hand-rolled harness: one agent with the skill, one without, a small `grade.py` over the outputs. Two findings shaped how we work now:

- **The skill earned its keep on pre-merge hygiene.** With four specs and 46 assertions, the skill scored 100% against 84.7% for plain Claude. Only two assertions discriminated (a security verdict in the PR body, and splitting work into three or more commits); correctness, conventional commits and tests were handled by baseline unprompted. Today's Claude implements tight specs well without help, so the skill's value is in what reviewers notice.
- **Shorter prose won on every axis.** Trimming the skill (compressing test-strategy discovery, adding concrete commit-split patterns, naming the "impl + docs = 2 commits" anti-pattern) took the pass rate from 87.9% to 100%, duration down 36% and tokens down 22%. The longer version had made two runs over-generalize "don't push" into "don't commit either". The review step was kept because, on one messy spec, it caught a real float-precision bug; it has since moved to `/wf:pr`, which dispatches the `wf:reviewer` agent on the committed branch.

Every cell in that benchmark was n=1, which is why the single-seed principle above exists. The harness has been replaced by `claude plugin eval`, so these results are no longer reproducible with the repo's tools.

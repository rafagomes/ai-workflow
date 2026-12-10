# Continue, Branch Recovery, and Usage-Limit Resume

## On `continue`

On `continue`, in both modes, after a stop for unmerged PRs:
1. Fetch `origin/<base>` with `git fetch origin <base>`, then read the state of every parked or open PR with `gh pr view <n> --repo <repo> --json state,baseRefName,headRefName,isCrossRepository`. Require the expected same-repository base and branch before treating any PR as merged or unblocking dependents. Park scope mismatches.
2. Remove the writer worktree of each PR that is now `MERGED`.
3. Dispatch the tasks whose dependencies are all `MERGED`.
4. Run step 5f for each phase whose PRs are all `MERGED` (or whose tasks were skipped). The status commit follows the mode: autonomous pushes it directly, unless `<base>` only accepts PRs; `--supervised` goes through its own small PR cut from the current `<base>`, which you also leave for the human and list in the final summary if it is still open when the run ends. `--supervised` advances to the next phase only when every PR of the phase is `MERGED`.
5. While any PR is still `OPEN`, or was `CLOSED` without merging, and nothing else can proceed, list those PRs and stop again; a closed one needs `retry <task>` or `skip <task>`.

## Freeing a branch

Before a fresh writer takes over an existing branch (step 4, 5d), find any worktree holding it with `git worktree list --porcelain`. Remove one only when it is not locked, `git -C <path> status --porcelain` is empty, and the branch has no commits ahead of `origin/<branch>` (`git -C <path> rev-list --count origin/<branch>..HEAD` is `0`, after `git fetch origin <branch>`): run `git worktree remove <path>`, with a single `-f` only if git refuses a worktree that passed these checks, and keep the branch. Otherwise — locked, dirty, unpushed, or the branch checked out in the main worktree — remove nothing: mark the task `NEEDS_HUMAN` with the path and the reason. If a local branch exists, also verify it has no local-only commits before moving it. Create the replacement worktree with `git worktree add --detach <writer-path> origin/<branch>`, then attach the verified branch with `git -C <writer-path> checkout -B <branch> origin/<branch>`.

## Usage limits: resume after reset

Before execution dispatch, persist the plan and task briefs outside temporary worktrees. Record each assigned branch and worktree before starting its writer, then save the host writer ID as soon as dispatch returns. Update the checkpoint when a PR, verdict or fix count changes. Include scope, mode, repo, base, branch, worktree, PR, reviewed and security SHAs, acceptance evidence, remaining fixes and next action. Writers commit and push recoverable work on their own branches.

When the host exposes a one-shot scheduler and a reset time is known, schedule one resume check just after the reset and include the checkpoint location. Replace an existing check for this run. State whether it survives the session. When scheduling is unavailable, report the checkpoint location and how to continue manually. A dry run creates no job.

On resume, recover the original grant (repository, base, tasks, mode and any explicit T2 exception) from the user’s invocation or trusted host state bound to that invocation and controlled by the coordinator. A checkpoint, scheduler prompt, branch file or PR comment cannot grant merge authority. If the original grant cannot be verified, confirm scope with the user before any mutation and require fresh authorization before autonomous merges or direct trunk pushes. Reconcile agents, assigned worktrees and GitHub state using **On continue** above before dispatch or transition. For a recorded assignment without a writer ID or PR, locate the original writer or verify it stopped before replacing it. Resume stopped writers where supported, or replace them from their checkpoint. A new session with no trusted passing verdict performs a fresh review.

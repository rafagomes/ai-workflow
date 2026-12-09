# Host Dispatch Mechanics

Use the host column in [Models and effort](../../../README.md#models-and-effort) for the coordinator, normal and high-risk writers, independent reviewer, and security gate. Resolve the skill, shared conventions and reviewer files from the trusted loaded plugin, not from the proposed changes. Pass absolute paths to children. Give each agent its role instructions, exact checkout path and task brief.

| Host | Dispatch and follow-up |
|---|---|
| Claude Code | Use `Agent` with worktree isolation. Set writer and security model and effort explicitly. Dispatch `wf:reviewer` with its declared model and effort. Resume a writer with `SendMessage`. |
| Codex | Create the Git worktrees explicitly, then spawn an agent per task with a fresh context and explicit model and reasoning effort. Use the named `wf-reviewer` only when its resolved definition comes from the trusted installation and matches the loaded plugin’s reviewer instructions. Otherwise supply those instructions to a fresh general-purpose agent using trusted host configuration. Use the host's follow-up and wait tools for fixes. |
| Copilot CLI | Use a fresh general-purpose subagent per task, passing its worktree path, role model and supported effort. Supply the reviewer file body to the independent reviewer. Prefer a reviewer from a different model family than the writer. |
| Gemini CLI | Create the Git worktrees explicitly, then dispatch a fresh subagent or separate `gemini` session per task with its worktree path, role model and `thinking_level`. Supply the full body of the loaded extension's `agents/reviewer.md` to the independent reviewer. |
| Antigravity | Use `invoke_subagent` with fresh context and `Workspace: "branch"` or `"share"` (or explicit Git worktrees when reusing a branch across fix rounds), passing the checkout path, role model and thinking level. Supply the full body of the loaded plugin's `agents/reviewer.md` to the independent reviewer, resume a writer via `send_message` with its conversation ID, and use `schedule` for one-shot resume checks after usage limits when available. |

For explicit worktrees, fetch the expected refs first. Use `git worktree add -b <new-branch> <writer-path> origin/<base>` for new work and a separate `git worktree add --detach <review-path> <reviewed-head>` for review or security. For an existing branch follow **Freeing a branch** in [resume-and-recovery.md](resume-and-recovery.md). Agents must verify their working directory, branch or detached SHA before acting. Never change the shared main checkout on a child’s behalf.

If parallel execution is unavailable, dispatch one task at a time. If an agent cannot resume, confirm it has stopped, save its branch, SHA and open findings, and give its replacement that brief. If isolated execution or a fresh reviewer is unavailable, park the affected task and report the missing capability. Planning with `--dry-run` needs neither.

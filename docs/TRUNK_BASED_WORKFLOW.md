# Trunk-Based Development with AI

Keep `main` deployable. Start one short-lived branch per concern, verify the real behavior, open a PR, and delete the branch after merging.

---

## The seven rules

See [global agent instructions](../dotfiles/CLAUDE.md#trunk-based-workflow) for the full rules.

1. **One trunk.** Branch from `main` and keep it deployable. Use tags for releases.
2. **Short branches.** Aim to merge within hours to about two days.
3. **Typed names.** Use a prefix such as `feat/`, `fix/`, or `docs/`.
4. **One concern per PR.** Around 1,000 added source lines or 40 changed source files, check whether the PR contains separate concerns. Exclude tests, generated files, lockfiles, pure moves, and deletions.
5. **Independent slices.** Build each slice end to end and branch it from `main`.
6. **Feature flags.** Put unfinished behavior behind a default-off flag.
7. **Clean up.** Delete the local and remote branches and remove the worktree after merge.

---

## Risk-tiered review

Choose the highest applicable [risk tier](../dotfiles/CLAUDE.md#risk-tiers). Record it in the PR’s `## Risk` section. If the reviewer finds a higher tier, update the PR.

| Tier | What | Review |
|------|----------------|---------------|
| **T0** | Prose typo or formatting, changelog, version bump | Review may be skipped. Agent instructions require review. |
| **T1** | An ordinary change. | One independent [reviewer](../agents/reviewer.md) pass on the reviewed head |
| **T2** | Security boundary, migration, CI/CD, public contract, shared core, or hard-to-reverse change | Fresh reviewer, security review when applicable, and maintainer merge by default |

---

## How the skills enforce it

Define the outcome with `/wf:spec`. Use `/wf:feature` for one slice or `/wf:fix` for a bug. The writer checks the affected code locally, exercises the real user path, and leads the PR test plan with evidence the developer can inspect. [Verification workflow](SKILL_QUALITY.md#verification-workflow)

### From draft to merge

![Draft PR, fresh review and acceptance evidence at the current head, ready when gates pass, then an authorized merge. Fix findings or keep the PR in draft if blocked.](assets/draft-to-merge.svg)

1. Open a draft with the test plan. The fresh reviewer checks evidence at the current PR head and replays required acceptance for T2 changes or when the evidence is inconclusive. Run a security review when the diff warrants one.
2. Fix blocking findings within two cycles. Blocked acceptance or an exhausted fix budget keeps the PR in draft.
3. Match the verdict, required acceptance, and any security clearance to the PR head and source ref. Check scope and refs before and after marking ready. Keep the PR in draft if evidence cannot be matched. Review a changed head once. If it changes again, leave the PR in draft. For an inconclusive final check, try to restore draft and report the observed state.
4. The maintainer merges by default. Authorized Autopilot requires a repository-enforced target and merges with the reviewed SHA after CI passes or when the repository has neither CI nor required checks. Confirmed CI failures use the fix budget. Inconclusive CI or a deferred merge queue parks the merge. A changed head returns to review. T2 needs explicit T2 merge authorization.

`/wf:pr --draft` keeps a passing PR in draft. The [PR skill](../skills/pr/SKILL.md) describes when `--no-review` applies. [Autopilot](../skills/autopilot/SKILL.md) covers retries and supervised delivery across Claude Code, Codex and Copilot CLI. Choose the host’s coordinator and reviewer from [Models and effort](../README.md#models-and-effort).

---

## Recipes

### A small feature (one concern)

```bash
# 1. Branch + worktree under .claude/worktrees/ (ignore that path once, globally)
if ! git check-ignore -q .claude/worktrees/x; then
  f=$(git config --global core.excludesFile || echo "${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore")
  f=${f/#\~/$HOME}; mkdir -p "$(dirname "$f")" && echo '.claude/worktrees/' >> "$f"
  git check-ignore -q .claude/worktrees/x || echo "warning: .claude/worktrees/ still not ignored (check $f)" >&2
fi
git fetch origin
git worktree add -b feat/user-avatar-upload .claude/worktrees/avatar origin/main
cd .claude/worktrees/avatar

# 2. Write the spec in the same worktree
/wf:spec user-avatar-upload

# 3. Implement, then ship
/wf:feature user-avatar-upload
# Feature runs the applicable checks and records runtime evidence.
# Review the diff, then:
/wf:commit
/wf:pr
```

Once GitHub shows the PR as **Merged**, return to the main checkout and remove the clean worktree with `git worktree remove .claude/worktrees/avatar`. Confirm the local branch still points to the merged PR’s head before deleting it with `git branch -d feat/user-avatar-upload`. A squash or rebase merge may require `-D` after that check. Delete the remote branch only if it still exists at that head.

### A larger feature (sliced)

```bash
# 1. Spec — /wf:spec sees more than one concern and slices
/wf:spec oauth-integration

# Produces:
# docs/specs/002_oauth-integration/README.md       (index)
# docs/specs/002_oauth-integration/001_provider-config.md
# docs/specs/002_oauth-integration/002_callback-handler.md
# docs/specs/002_oauth-integration/003_session-wiring.md
# docs/specs/002_oauth-integration/004_ui-login-button.md
# Each sub-spec names the feature flag: `oauth_enabled` (default off)

# 2. Land the approved spec in its own docs PR before starting the slices.
# 3. Fetch trunk and start each slice in its own worktree.
git fetch origin
git worktree add -b feat/oauth-integration-provider-config .claude/worktrees/oauth-1 origin/main
cd .claude/worktrees/oauth-1
/wf:feature docs/specs/002_oauth-integration/001_provider-config.md
# review the diff, then `/wf:commit` + `/wf:pr`
# after merge: cd back, `git worktree remove .claude/worktrees/oauth-1`, delete the branch
# repeat for 002, 003, 004

# 4. Flip the flag when 004 merges (or on product's timeline)
```

Note: slices 002–004 are cut from `main` *after* 001 is merged — never stacked on 001's branch.

### A bug fix

```bash
/wf:fix "login fails when password contains ';'"
# Lands on fix/login-semicolon. Review the diff, then `/wf:commit` + `/wf:pr`.
```

### Emergency rollback

Trunk-based doesn't need `hotfix/*` branches. Options, in order of preference:

1. **Turn off the feature flag** if it isolates the affected behavior.
2. **Revert the offending commit** (`git revert <sha>`) on a `fix/revert-<topic>` branch → PR → merge.
3. **Roll forward** with a new fix on `fix/<slug>`.

---

## FAQ

**Q: How do we do releases without `release/*` branches?**
A: Tag `main` at the point you want to release (`git tag v1.4.0`). Deploy from the tag. If you need to patch the release, cherry-pick onto a short-lived `fix/<slug>` branch, re-tag (`v1.4.1`), re-deploy. No long-lived release branch required.

**How should I split a large PR?** Split by concern into independently mergeable slices. Keep a cohesive change together and explain its size in the PR.

**How do I start with flags?** Use a default-off config value. Add a flag service when you need runtime toggles or targeted rollout.

**Can I use multiple worktrees?** Yes. Give each slice its own branch and worktree. See [Autopilot](../skills/autopilot/SKILL.md) for agent-managed delivery.

**Q: What about GitHub branch protection — is it required?**
A: Recommended. This repo's own minimum, which is a sensible default for any project:
- Require a pull request before merging to `main`
- Require the CI status checks to pass (here: `validate`, `shellcheck`, `installer`, `hooks`, `codex`, `links`)
- Require linear history (no merge commits: squash or rebase)
- Auto-delete merged branches
- No required approvals when there is a single maintainer: the fresh-context reviewer and CI are the gate, and you merge. A team adds required approvals (and dismissal of stale ones on new commits) on top.

Manual delivery uses these settings to enforce repository policy. Autonomous delivery also requires a repository-side policy that confines the merge identity to the authorized target.

---

## Further reading

- [Trunk-Based Development](https://trunkbaseddevelopment.com/) — the canonical reference
- [DORA research](https://dora.dev/capabilities/trunk-based-development/) — the trunk-based development capability and its link to delivery performance
- The global `CLAUDE.md` (`dotfiles/CLAUDE.md`) → **Trunk-Based Workflow** and **Risk tiers** — the terse rules

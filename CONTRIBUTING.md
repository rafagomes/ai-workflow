# Contributing to ai-workflow

Thanks for your interest in contributing. This guide covers how to report issues, suggest improvements, and submit changes.

## Reporting Bugs

Open an [issue](https://github.com/rafagomes/ai-workflow/issues/new?template=bug_report.md) with:

- **What happened** — the actual behavior
- **What you expected** — the correct behavior
- **Steps to reproduce** — minimal instructions to trigger the bug
- **Environment** — OS, Claude Code version, shell

## Suggesting Features

Open an [issue](https://github.com/rafagomes/ai-workflow/issues/new?template=feature_request.md) with:

- **Problem** — what you're trying to do and why the current toolkit doesn't support it
- **Proposed solution** — how you'd like it to work
- **Alternatives considered** — other approaches you thought about

## Submitting Changes

### Setup

1. Fork the repository
2. Clone your fork:
   ```bash
   git clone https://github.com/<your-username>/ai-workflow.git
   cd ai-workflow
   ```
3. Create a branch:
   ```bash
   git checkout -b feat/your-feature
   ```

### Development

After making changes, validate the plugin and try it in a session:

```bash
claude plugin validate .
claude --plugin-dir .
```

Skills and agents are discovered from `skills/` and `agents/`; nothing needs registering. `install.sh` and `uninstall.sh` only handle the global `CLAUDE.md` and `settings.json`, plus, with `--codex`, `~/.codex/AGENTS.md` and the generated `wf-reviewer` agent. Codex reads the same `skills/` through `.codex-plugin/plugin.json` and `.agents/plugins/marketplace.json`; a skill that sets `disable-model-invocation: true` needs an `agents/openai.yaml` with `allow_implicit_invocation: false`. Gemini CLI reads `gemini-extension.json`, `commands/wf/*.toml`, and `hooks/gemini-hooks.json`; Antigravity loads `skills/` via `skills.json` and `hooks/antigravity-hooks.json`.

#### CI

`.github/workflows/ci.yml` runs on every pull request and on pushes to `main`. Choose local checks from this table based on what the change can affect.

| Job | What it checks | Run locally |
|-----|----------------|-------------|
| `validate` | The plugin and marketplace manifests | `claude plugin validate .` (warnings about the missing `version` and icon are expected) |
| `shellcheck` | Every tracked `*.sh` | `git ls-files -z '*.sh' \| xargs -0 shellcheck` |
| `installer` | `install.sh` and `uninstall.sh`, against a throwaway `HOME` and `CLAUDE_DIR` | `bash tests/install_test.sh` |
| `hooks` | The guardrail hook (`hooks/guard.sh`) against JSON fixtures | `bash tests/hooks_test.sh` |
| `codex` | The Codex manifest, marketplace, every `SKILL.md` frontmatter and every `agents/openai.yaml` (offline, standard library only) | `python3 -I tests/check_codex.py` |
| `gemini` | The Gemini CLI manifest, Gemini/Antigravity hooks, `commands/wf/*.toml` wrappers, Gemini model guidance, and 24 KB skill-body cap (offline, standard library only) | `python3 -I tests/check_gemini.py` |
| `links` | Relative links and anchors in tracked Markdown (external URLs are not checked) | `python3 -I tests/check_links.py` |

The guardrail hook (`hooks/guard.sh`) is a heuristic on raw text, not a shell parser: quotes, backslashes, backticks and parentheses become spaces, commands split at `;`, `&`, `|` and newlines (a segment with an unbalanced quote is joined to the next), and every word `git` or `gh` in a segment is read as a command. Quoting cannot hide a command, so the hook fails closed, and any text that literally contains a forbidden command is blocked too, in a commit or PR body, an `echo` or `grep` string or a heredoc. Workarounds: `git commit -F <file>`, `gh pr create` or `gh pr comment` with `--body-file <file>`, or `WF_GUARD=off` in the settings `env` for a deliberate session. Change the hook only with a fixture in `tests/hooks_test.sh` for every case you handle.

CI is free-only: no API keys or secrets, no LLM calls (so no `claude plugin eval`), no paid services. Third-party actions are pinned to a full commit SHA with the version in a comment, and the workflow token is read-only. Keep it that way when you change the workflow.

### Commit Conventions

This project uses [Conventional Commits](https://www.conventionalcommits.org/):

```
feat:       New skill, agent, or capability
fix:        Bug fix in existing functionality
refactor:   Code restructuring without behavior change
docs:       Documentation changes
chore:      Maintenance (install scripts, config)
test:       Test additions or changes
perf:       Performance improvement
build:      Build or packaging changes
ci:         CI configuration (`.github/workflows/`)
security:   Security fix or hardening
```

Each commit should leave the toolkit in a working state. Split unrelated changes into separate commits.

### Pull Requests

1. Keep PRs focused — one concern per PR
2. Write a clear description of what changed and why
3. Link to any related issues
4. Fill in the PR template and choose a [risk tier](docs/TRUNK_BASED_WORKFLOW.md#risk-tiered-review). Review changes to agent instructions.
5. Run the [local checks](#ci) that cover the change and affected callers.
6. Use `/wf:verify` for observable behavior. Lead the test plan with the result and inspectable evidence or blocker. Include the tested revision, steps, and expected outcome. When authorized to update a linked issue, add a short outcome and link to the PR evidence there.

### What Makes a Good Skill

If you're contributing a new skill:

- **Single purpose** — one clear workflow per skill
- **Self-contained** — the SKILL.md should include all instructions Claude needs
- **Consistent** — follow the patterns in existing skills
- **Documented** — update the README skills table and tree, the changelog, and the other docs listed in the table in `CLAUDE.md`

For workflow changes, follow the [verification workflow](docs/SKILL_QUALITY.md#verification-workflow). Run `bash tests/pr_ready_test.sh` for the focused readiness regression and use the [GitHub replay](docs/SKILL_QUALITY.md#replay-a-pr-head-change) for changes to the transition.

## Code of Conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md). By participating, you agree to uphold it.

## Questions?

Open a [discussion](https://github.com/rafagomes/ai-workflow/discussions) or an issue. No question is too small.

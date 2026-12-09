<h1 align="center">AI Workflow</h1>

<p align="center">
  <strong>A spec-driven, trunk-based delivery workflow for <a href="#quick-start">Claude Code</a>, <a href="#use-with-codex">Codex</a>, <a href="#use-with-github-copilot-cli">GitHub Copilot CLI</a>, <a href="#use-with-gemini-cli">Gemini CLI</a> and <a href="#use-with-antigravity">Antigravity</a>.</strong>
</p>

<p align="center">
  <a href="https://github.com/rafagomes/ai-workflow/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/rafagomes/ai-workflow/ci.yml?branch=main&style=flat-square&label=CI" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/rafagomes/ai-workflow?style=flat-square" alt="License"></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/github/v/tag/rafagomes/ai-workflow?style=flat-square&label=version" alt="Version"></a>
  <a href="https://github.com/rafagomes/ai-workflow/issues"><img src="https://img.shields.io/github/issues/rafagomes/ai-workflow?style=flat-square" alt="Issues"></a>
  <a href="https://github.com/rafagomes/ai-workflow/stargazers"><img src="https://img.shields.io/github/stars/rafagomes/ai-workflow?style=flat-square" alt="Stars"></a>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#skills">Skills</a> ·
  <a href="#optional-global-conventions">Global conventions</a> ·
  <a href="#documentation">Docs</a>
</p>

---

## Quick start

Install [Claude Code](https://docs.anthropic.com/en/docs/claude-code). To open PRs from any host, install [`gh`](https://cli.github.com) and run `gh auth login`.

```bash
claude plugin marketplace add rafagomes/ai-workflow
claude plugin install wf@ai-workflow
```

Then, in any project:

```
/wf:spec rate-limiting                           # write the spec, with verification criteria
/wf:feature rate-limiting                        # implement it, test it, and replay the user flow
/wf:commit                                       # logical conventional commits
/wf:pr                                           # draft PR → independent review → ready
```

The spec needs to be in the implementation checkout. If you use a separate worktree, create it before writing the spec or use a spec already on trunk.

For flows you replay often, run `/wf:setup-verification <flow>` once to record a proven recipe. Run `/wf:verify <flow>` to replay it on its own.

Run the local checks that cover the change and affected callers. For observable changes, inspect the result through the normal user path and lead the handoff with the screenshot, recording, generated file, or output that shows it. CI runs its configured checks.

<sub>Inside a session the same install is `/plugin marketplace add rafagomes/ai-workflow` and `/plugin install wf@ai-workflow`. Update with `claude plugin update wf@ai-workflow`; remove with `claude plugin uninstall wf@ai-workflow`.</sub>

## Use with Codex

Install the same plugin in [Codex](https://developers.openai.com/codex).

```bash
codex plugin marketplace add rafagomes/ai-workflow
codex plugin add wf@ai-workflow
```

The desktop app also offers installation through `/plugins`.

For the named Codex reviewer and global conventions, clone this repo and run `./install.sh --codex` from the clone before starting a session. The installer creates `wf-reviewer` and links Codex’s `AGENTS.md` (`CODEX_HOME` if set). It also links Claude Code’s global instructions and, by default in the primary profile, its settings. Existing files are backed up. If the host cannot confirm the resolved reviewer comes from that installation and matches the bundled instructions, use a fresh general-purpose agent with the trusted plugin’s reviewer instructions. This also works for plugin-only installs. See [installer options](#optional-global-conventions).

Start a new Codex session, review and trust the guardrail hook in `/hooks`, and run `$spec rate-limiting`, `$feature rate-limiting`, `$commit`, then `$pr`.

Use `$setup-verification` and `$verify` to save and replay a flow. Run `$autopilot --phase 001 --dry-run` to inspect a phase before dispatching writers.

## Use with GitHub Copilot CLI

From your project, start Copilot with the workflow checkout loaded:

```sh
copilot --plugin-dir /absolute/path/to/ai-workflow
```

Use `copilot --plugin-dir /absolute/path/to/ai-workflow skill list` to check discovery. In the interactive session, run `/wf:feature <spec-path>` or `/wf:autopilot --phase 001 --dry-run`. Explicit-only skills such as Autopilot need the interactive slash command. Passing the same text with `copilot -p` can leave the skill unloaded. In the skill text, `/wf:<name>` refers to the corresponding installed skill on your host. Where personal workflow instructions are absent, use the plugin’s [shared conventions](dotfiles/CLAUDE.md) for risk tiers and security triggers.

## Use with Gemini CLI

Install the extension in [Gemini CLI](https://geminicli.com) from GitHub or a local clone:

```bash
gemini extensions install https://github.com/rafagomes/ai-workflow
# or, from a local clone:
gemini extensions link /absolute/path/to/ai-workflow
```

This loads all 17 workflow skills (`skills/`), `/wf:<name>` slash command wrappers (`commands/wf/*.toml`), and the shared conventions (`dotfiles/CLAUDE.md` via `contextFileName`).

To enable the optional `BeforeTool` guardrail hook on `run_shell_command`, merge [`hooks/gemini-hooks.json`](hooks/gemini-hooks.json) into `~/.gemini/settings.json` (or `.gemini/settings.json`), keeping [`hooks/hooks.json`](hooks/hooks.json) untouched for Claude Code and Codex manifest validation. It invokes `$HOME/.gemini/extensions/wf/hooks/guard.sh`, which works for both `gemini extensions install` and `gemini extensions link` (update the path if your extension directory differs).

In an interactive session, run `/wf:spec rate-limiting`, `/wf:feature rate-limiting`, `/wf:commit`, `/wf:pr`, or `/wf:autopilot --phase 001 --dry-run`. For `/wf:pr` and `/wf:autopilot`, dispatch a fresh subagent or separate `gemini` session with the loaded extension's [reviewer instructions](agents/reviewer.md) and the **Independent review** model below.

## Use with Antigravity

Clone or symlink this repository to `~/.gemini/config/wf` (or point `.agents/skills.json` at a project-local path) and register its `skills/` directory in `~/.gemini/config/skills.json`:

```json
{
  "entries": [
    { "path": "~/.gemini/config/wf/skills" }
  ]
}
```

To enable the optional `PreToolUse` guardrail hook on `run_command`, merge [`hooks/antigravity-hooks.json`](hooks/antigravity-hooks.json) into `~/.gemini/config/hooks.json` (or `.agents/hooks.json`); it runs `$HOME/.gemini/config/wf/hooks/guard.sh`. Skills reference [`dotfiles/CLAUDE.md`](dotfiles/CLAUDE.md) for shared conventions; you can also symlink it to `~/.gemini/config/GEMINI.md`, `.agents/GEMINI.md`, or `.agents/AGENTS.md` if you want those rules loaded in every session (plain Markdown without frontmatter is not loaded from `.agents/rules/`). For `/wf:pr` and `/wf:autopilot`, use `invoke_subagent` with fresh context (and `send_message` to resume writers) using the loaded [reviewer instructions](agents/reviewer.md).

## How it works

Start with a spec or bug report. Build and run the affected path the way a user would. A fresh reviewer checks the committed revision before the draft PR becomes ready.

![Spec or bug report, build and test, replay the user flow when applicable, then fresh review at the current PR head.](docs/assets/workflow.svg)

You control merges by default. [See the PR review and merge decisions.](docs/TRUNK_BASED_WORKFLOW.md#from-draft-to-merge)

## Models and effort

Choose the **Coordinator** row for the main Autopilot session. A standalone skill runs in your current session. The Skills tables below identify its recommended role. Starting a skill does not switch your main model. Select it in the host’s model picker before invoking the skill. For example, start Claude Code with `claude --model opus --effort high`, select Astra and high effort in Codex’s `/model` picker, start Copilot with `copilot --model gemini-4-neon --reasoning-effort high` (including `--plugin-dir` when loading a local checkout), or start Gemini CLI / Antigravity with `gemini --model gemini-4-neon` or `agy --model gemini-4-neon` (or `/model`).

| Role | Claude Code | Codex | Copilot CLI | Gemini CLI & Antigravity |
|---|---|---|---|---|
| Coordinator | Opus high | Astra high | Neon high | Neon high |
| Planning | Opus high | Astra high | Neon high | Neon high |
| Architecture | Fable high or Opus high | Astra high | Astra high | Carbon high |
| Spec | Opus high | Sol high | Neon high | Neon high |
| Implementation | Sonnet medium | Sol high | Sol high | Hydrogen high |
| High-risk implementation | Opus medium | Astra high | Neon high | Neon high |
| Diagnosis | Opus medium | Astra high | Neon high | Neon high |
| Routine | Sonnet medium | Sol medium | Sol medium | Hydrogen medium |
| Visual verification | Sonnet medium | Sol medium | Neon medium | Hydrogen medium |
| PR drafting | Sonnet medium | Sol medium | Neon medium | Hydrogen medium |
| Independent review | Opus xhigh | Astra xhigh | Opus xhigh for GPT/Gemini writers, Astra xhigh for Claude writers | Carbon high |
| Security | Opus xhigh or Fable high | Astra xhigh | Astra xhigh or Fable high | Carbon high |

Astra and Sol denote `gpt-6.2-astra` and `gpt-6.2-sol`. Carbon, Neon and Hydrogen denote `gemini-4-carbon`, `gemini-4-neon` and `gemini-4-hydrogen` with their `thinking_level` (`high` or `medium`); when `gemini-4-carbon` is unavailable on your tier, substitute `gemini-4-neon` at `xhigh`. Claude Code uses its Opus, Sonnet and Fable aliases. Copilot’s Opus and Fable recommendations refer to `claude-opus-5.5` and `claude-fable-5.2` when offered by your account.

Use the strongest available reasoning model for high-risk writing, independent review and security. Use a balanced coding model for routine implementation. Select an available equivalent and its closest supported effort when the preferred setting is unavailable. Record substitutions and identify inherited or unknown settings. A model substitution still requires a fresh reviewer. [Copilot model selection](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-programmatic-reference) · [OpenAI reasoning effort](https://developers.openai.com/api/docs/guides/reasoning)

## Skills

### Plan

| Skill | Model role | Produces |
|---|---|---|
| [`/wf:prd`](skills/prd/SKILL.md) | Planning | `docs/PRD.md` — an interview-driven product requirements document |
| [`/wf:architecture`](skills/architecture/SKILL.md) | Architecture | `docs/ARCHITECTURE.md` — the system (components, data flow, stack, deployment) and how it is engineered (testing strategy, replayable user flows, dev environment, CI/CD) |
| [`/wf:threat-model`](skills/threat-model/SKILL.md) | Security | `docs/THREAT_MODEL.md` — a STRIDE-style threat model |
| [`/wf:adr [title]`](skills/adr/SKILL.md) | Planning | `docs/adr/NNNN-<slug>.md` — an architecture decision record |
| [`/wf:roadmap`](skills/roadmap/SKILL.md) | Planning | `docs/roadmap/NNN_<phase>.md` — a phased roadmap, one file per phase. Asks whether to file GitHub milestones and issues and, once the roadmap is on the trunk branch, hands off to `/wf:issues` |
| [`/wf:spec <feature>`](skills/spec/SKILL.md) | Spec | `docs/specs/NNN_<feature>.md` — a spec with verification criteria and replayable acceptance scenarios for observable behavior, sliced when it is more than one concern (the check triggers at ~1,000 source lines or ~40 files); each slice carries a risk tier |
| [`/wf:issues <roadmap or spec>`](skills/issues/SKILL.md) | Routine | GitHub milestones and issues — one milestone per phase, one issue per task or slice, with the execution waves planned (what can run in parallel) and shared-file sequencing flagged |

### Design

| Skill | Model role | Does |
|---|---|---|
| [`/wf:design [flow]`](skills/design/SKILL.md) | Planning | Design system, brand guide and screens in Paper (needs the Paper MCP) |
| [`/wf:verify-design [page]`](skills/verify-design/SKILL.md) | Visual verification | Diffs the running UI against the Paper artboards in a real browser, fixes mismatches, and records evidence for the changed flow (needs the Paper and Playwright MCPs) |

### Build

| Skill | Model role | Does |
|---|---|---|
| [`/wf:feature <spec>`](skills/feature/SKILL.md) | Implementation · High-risk implementation for T2 | Implements one spec or slice with focused tests, replays the relevant user path, runs checks, and stops at the working tree. `--commit` also commits; `--pr` also opens the PR and runs its review |
| [`/wf:fix <description or issue>`](skills/fix/SKILL.md) | Diagnosis | Root-cause diagnosis, minimal fix, and evidence the reported scenario now passes |
| [`/wf:setup-verification [flow]`](skills/setup-verification/SKILL.md) | Routine | Runs one user flow with existing tools, then adds the proven replay recipe to the project’s docs for reuse |
| [`/wf:verify <spec or flow>`](skills/verify/SKILL.md) | Routine | Replays the decisive scenario through the user’s real entry point and reports `PASS`, `FAIL`, or `BLOCKED` with evidence |
| [`/wf:autopilot [roadmap or phase file]`](skills/autopilot/SKILL.md) | Coordinator | Delivers a roadmap, a phase (`--phase <NNN>`) or a GitHub milestone (`--milestone <N>`): each task is developed in a worktree, verified through the real entry point, and reviewed in a fresh context. Authorized merges are pinned to the reviewed PR head and require a repository-enforced target. T2 (high-risk) PRs are parked for your merge; `--supervised` leaves every PR open for you; `--dry-run` prints the plan. Checkpoints progress and schedules a resume when the host supports it. Runs only when you type it |
| [`/wf:new-project <name> [stack]`](skills/new-project/SKILL.md) | Routine | Scaffolds a new repo: `CLAUDE.md` importing a shared `AGENTS.md` with the real commands, Makefile with lint and test targets, Claude lint-on-edit hook, secret-scanning pre-commit, a free GitHub Actions CI workflow, docs skeleton. Refuses a non-empty directory unless you confirm. Runs only when you type it |

### Ship

| Skill | Model role | Does |
|---|---|---|
| [`/wf:commit`](skills/commit/SKILL.md) | Routine | Splits the working tree into logical conventional commits. Local only |
| [`/wf:pr [--draft] [--no-review]`](skills/pr/SKILL.md) | PR drafting → Independent review → Security when triggered | Opens a draft with the deliverable evidence. A fresh reviewer checks the current head and replays the flow when risk or evidence warrants it. Marks the reviewed head ready after findings are resolved |

> [!NOTE]
> There is no review skill. To review someone else's branch or PR, use a fresh agent with the [reviewer instructions](agents/reviewer.md). Claude Code also provides `/code-review` and `/security-review`.

The optional [Rlabs brand design skill](extras/skills/rlabs-design/SKILL.md) uses the Planning role.

## Pick your path

Not every change needs every step.

| You have… | Run |
|---|---|
| A bug | `/wf:fix` → `/wf:commit` → `/wf:pr` |
| A small, well-understood change | `/wf:spec` → `/wf:feature` → `/wf:commit` → `/wf:pr` |
| A feature larger than one PR | `/wf:spec` (it slices) → `/wf:issues` → `/wf:feature` per slice |
| A new project | `/wf:new-project` → `/wf:prd` → `/wf:architecture` → `/wf:threat-model` → `/wf:roadmap` → `/wf:spec` per task |
| An inherited codebase with no docs | `/wf:architecture` first — it explores the code and asks you to confirm what it found — then `/wf:threat-model` if needed, then specs as you go |
| A planned phase to deliver unattended | `/wf:autopilot --phase <NNN>` (add `--supervised` to keep the merge) |
| A user flow you verify regularly | `/wf:setup-verification <flow>` once, then `/wf:verify <flow>` whenever you need fresh evidence |
| A decision worth remembering | `/wf:adr` |

## Optional: global conventions

A plugin cannot ship a global `CLAUDE.md` or user settings. To get those, clone the repo and run the installer:

```bash
git clone https://github.com/rafagomes/ai-workflow.git
cd ai-workflow
./install.sh
```

It symlinks two files into `~/.claude/`. A file already there is moved to `<name>.bak.<timestamp>` first:

| Installed as | What it is |
|---|---|
| `~/.claude/CLAUDE.md` | Conventions applied to every project: verify before claiming done, conventional commits split by concern, spec first and implemented through the `wf` workflow, a fresh reviewer for every branch, human-gated merges, the trunk rules |
| `~/.claude/settings.json` | Your settings, seeded from `settings.example.json` on first run and never tracked. The seed holds a desktop-notification hook and a plugin list (`wf` plus a handful of official plugins) with this repo registered as a marketplace. It sets no permission mode and no model — read it before the first run |

`./uninstall.sh` removes the symlinks that point into this clone and restores the backups.

<details>
<summary><strong>Installer flags</strong></summary>

<br/>

| Flag | Effect |
|---|---|
| `--no-settings` | Leave `settings.json` alone |
| `--with-settings` | Link `settings.json` even into a secondary profile |
| `--extra` | Also link the personal skills under `extras/` |
| `--codex` | Also set up Codex: `~/.codex/AGENTS.md` and the `wf-reviewer` agent (see [Use with Codex](#use-with-codex)). `./uninstall.sh --codex` removes them |

</details>

<details>
<summary><strong>Multiple Claude Code profiles</strong></summary>

<br/>

Claude Code isolates profiles through `CLAUDE_CONFIG_DIR`. Point `CLAUDE_DIR` at a profile to install into it:

```bash
CLAUDE_DIR="$HOME/.claude-work" ./install.sh
```

A secondary profile keeps its own `settings.json` — account, theme, model and enabled plugins are the reason to have separate profiles — so only the primary `~/.claude` gets the repo's file unless you pass `--with-settings`. The plugin is installed per profile too: run the `claude plugin` commands with `CLAUDE_CONFIG_DIR` set.

</details>

<details>
<summary><strong>Upgrading from the symlink-based install (before 1.0)</strong></summary>

<br/>

Skills used to be symlinked into `~/.claude/skills/` and invoked by bare name (`/feature`). They now come from the plugin (`/wf:feature`).

1. `git pull` in your existing clone, at the path the old links point to.
2. `./uninstall.sh` — it sweeps the old skill, agent, command and review-guide symlinks and the `aiwf` launcher. It only removes links into its own clone.
3. `./install.sh`, then install the plugin as in [Quick start](#quick-start).

| Before | Now |
|---|---|
| `/factory <phase>` | `/wf:autopilot --phase <NNN> --supervised` |
| `/tdd` | `/wf:architecture` |
| `/security` | `/wf:threat-model` |
| `/review` | built-in `/code-review` |
| `/sec-review` | built-in `/security-review` |
| `aiwf update` | `claude plugin update wf@ai-workflow` |

</details>

## Under the hood

<details>
<summary><strong>Repository layout</strong></summary>

<br/>

```
ai-workflow/
├── .claude-plugin/
│   ├── plugin.json            # The wf plugin manifest
│   └── marketplace.json       # Lets this repo be added as a marketplace
├── .codex-plugin/plugin.json  # The wf plugin manifest for Codex
├── .agents/plugins/marketplace.json  # Lets this repo be added as a Codex marketplace
├── gemini-extension.json      # The wf extension manifest for Gemini CLI
├── commands/wf/<name>.toml    # Gemini CLI /wf:<name> command wrappers for the 17 skills
├── skills/<name>/SKILL.md     # The 17 cross-platform workflow skills
├── skills/<name>/agents/openai.yaml  # Codex invocation policy for explicit-only skills
├── skills/<name>/references/  # Templates and per-stack detail a skill reads only when needed
├── agents/reviewer.md         # The reviewer agent
├── hooks/                     # Claude/Codex hooks.json, Gemini CLI gemini-hooks.json, Antigravity antigravity-hooks.json, and guard.sh
├── dotfiles/CLAUDE.md         # Global conventions (symlinked to ~/.claude/CLAUDE.md)
├── settings.example.json      # Seed for your untracked settings.json
├── install.sh / uninstall.sh  # Symlink the two personal files above (--codex: AGENTS.md and the Codex reviewer agent)
├── extras/                    # Opt-in personal skills (./install.sh --extra)
├── evals/                     # Local-only plugin eval cases (docs/SKILL_QUALITY.md); never run in CI
├── CLAUDE.md                  # Rules for working IN this repo (not installed)
├── tests/                     # Offline CI checks (install, hooks, check_codex.py, check_gemini.py, check_links.py) and pr_ready_test.sh
├── .github/                   # workflows/ci.yml, issue templates, PR template
└── docs/
    ├── assets/                 # SVG workflow diagrams
    ├── TRUNK_BASED_WORKFLOW.md
    └── SKILL_QUALITY.md
```

The repo-root `CLAUDE.md` holds the rules for working inside this repo. It is not the global one and is not installed.

</details>

## Documentation

| Document | About |
|---|---|
| [Trunk-Based Workflow](docs/TRUNK_BASED_WORKFLOW.md) | Branch rules, PR decisions and recipes |
| [Skill Quality](docs/SKILL_QUALITY.md) | Runtime replay, focused CI and local skill evals |
| [Changelog](CHANGELOG.md) | What changed in each version |
| [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Code of Conduct](CODE_OF_CONDUCT.md) | Project policies |

**Related:** [claude-code-mods](https://github.com/rafagomes/claude-code-mods) — optional mods for the Claude Code interface (`english-coach`, `toolbar`) and the status line that used to ship here, installed separately.

## License

[MIT](LICENSE) — Rafa Gomes

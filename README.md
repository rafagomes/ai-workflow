<h1 align="center">AI Workflow</h1>

<p align="center">
  <strong>A spec-driven, trunk-based delivery workflow for <a href="https://docs.anthropic.com/en/docs/claude-code">Claude Code</a>.</strong><br/>
  You decide <em>what</em> to build. Agents build it from the spec. A separate agent reviews it. You merge.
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
  <a href="#pick-your-path">Pick your path</a> ·
  <a href="#optional-global-conventions">Global conventions</a> ·
  <a href="#documentation">Docs</a>
</p>

---

## Quick start

Requires [Claude Code](https://docs.anthropic.com/en/docs/claude-code) and the [`gh`](https://cli.github.com) CLI.

```bash
claude plugin marketplace add rafagomes/ai-workflow
claude plugin install wf@ai-workflow
```

Then, in any project:

```
/wf:spec rate-limiting                           # write the spec, with verification criteria
/wf:feature rate-limiting                        # implement it, with tests
/wf:commit                                       # logical conventional commits
/wf:pr                                           # draft PR → independent review → ready
```

That is the whole loop. Everything else in this README is detail.

<sub>Inside a session the same install is `/plugin marketplace add rafagomes/ai-workflow` and `/plugin install wf@ai-workflow`. Update with `claude plugin update wf@ai-workflow`; remove with `claude plugin uninstall wf@ai-workflow`.</sub>

## Use with Codex

The same skills, hook and reviewer also run in [OpenAI Codex](https://developers.openai.com/codex) (CLI and the ChatGPT desktop app). Codex reads the repo's `.agents/plugins/marketplace.json` and the `.codex-plugin/plugin.json` manifest; the skills are the same `skills/` folders Claude Code uses.

```bash
codex plugin marketplace add rafagomes/ai-workflow
```

Codex loads a plugin only in a session started after it is installed, so install first and then start a new session:

1. Install `wf`: open `/plugins`, find the `ai-workflow` marketplace and install it, or run `codex plugin add wf@ai-workflow`.
2. Start a new Codex session.
3. Open `/hooks` and trust the plugin's guardrail hook. Codex runs no hook before you have reviewed it.
4. Invoke a skill as `$feature rate-limiting` or pick it from `/skills`. Codex also starts a skill by itself when your request matches its description, except `autopilot`, `new-project`, and `setup-verification`, which are explicit-only (`agents/openai.yaml` sets `allow_implicit_invocation: false`).

A plugin cannot carry a global instructions file or custom agents, so for those clone the repo and run the installer with `--codex`:

```bash
./install.sh --codex
```

| Installed as | What it is |
|---|---|
| `~/.codex/AGENTS.md` | The same global conventions Claude Code gets as `~/.claude/CLAUDE.md` (a symlink into this clone; Codex reads `AGENTS.md`, not `CLAUDE.md`) |
| `~/.codex/agents/wf-reviewer.toml` | The reviewer as a Codex custom agent named `wf-reviewer`, generated from `agents/reviewer.md` so there is one source; its `effort` becomes `model_reasoning_effort`. Re-run `./install.sh --codex` after pulling to refresh it |

`CODEX_HOME` selects another Codex config dir. An existing file is moved to `<name>.bak.<timestamp>` first, as for Claude Code, and `./uninstall.sh --codex` removes only what the installer made (the link into this clone and the generated agent, recognised by its first line) and restores the backups. Without `--codex` the installer does not touch `~/.codex`.

What differs from Claude Code:

- `/wf:autopilot` needs Claude Code (worktree-isolated writers, resuming agents, scheduled resumes). In Codex run `$feature` per task instead.
- Codex has no `AskUserQuestion`, worktree isolation or `SendMessage`, and Codex custom agents are not shipped by plugins, which is why the reviewer needs `./install.sh --codex`.
- `/wf:autopilot` is the only Claude Code-only skill. The others fall back to asking their questions in chat where Codex has no `AskUserQuestion`, read `AGENTS.md` as well as `CLAUDE.md`, and dispatch the `wf-reviewer` agent.

## What you get

| Piece | What it means |
|---|---|
| **17 skills** | One per step, from the first product interview to the merged pull request. All namespaced `/wf:<name>`. |
| **A reviewer agent** | Read-only and fresh-context. It runs the project's checks itself and returns `PASS` or `FIX_REQUIRED`, plus the risk tier it assesses from the diff. Every behaviour-changing PR goes through it before it is marked ready. |
| **Guardrail hooks** | A `PreToolUse` hook on Bash blocks `--no-verify`, force-pushing or deleting the trunk, and `gh pr review --approve`, so those rules hold even when an agent forgets them. It reads the command as raw text, so quoting cannot hide a command, and any text that literally contains one is blocked too (a commit or PR body, an `echo`): use `git commit -F <file>` or `gh pr create --body-file <file>`, or `WF_GUARD=off` in the settings `env` for a deliberate session. It fails open when `jq` and `python3` are missing. |
| **Trunk-based by construction** | Short-lived branches, one PR per concern; review depth follows risk (T0, T1, T2), not size. Past ~1,000 added source lines or ~40 files is the prompt to check it is still one concern. [Why and how →](docs/TRUNK_BASED_WORKFLOW.md) |
| **Writer / reviewer separation** | The session that wrote the code never reviews it, and merging stays your decision unless you run `/wf:autopilot`, and even then a T2 (high-risk) PR waits for you. |
| **Optional global conventions** | A `CLAUDE.md` applied to every project: verification, commit style, the trunk rules, review before merge. |

## How it works

Documents flow downstream. Each skill reads what the previous ones wrote, so agents implement with full context instead of guessing.

```mermaid
flowchart LR
    subgraph Plan
        direction TB
        PRD["/wf:prd<br/>what and why"] --> ARCH["/wf:architecture<br/>system + engineering"]
        ARCH --> ROAD
        ARCH -.-> TM["/wf:threat-model<br/>when there are trust boundaries"]
        TM -.-> ROAD["/wf:roadmap<br/>phases and tasks"]
        ROAD --> SPEC["/wf:spec<br/>one concern per PR"]
        SPEC --> ISS["/wf:issues<br/>milestones + issues"]
        ROAD -.-> ISS
    end
    subgraph Build
        direction TB
        FEAT["/wf:feature<br/>one slice, with tests"]
        AUTO["/wf:autopilot<br/>a whole phase, end to end"]
    end
    subgraph Ship
        direction TB
        COMMIT["/wf:commit"] --> PR["/wf:pr<br/>draft → review → ready"]
        PR --> MERGE(["you merge"])
    end
    Plan --> Build
    FEAT --> COMMIT
    AUTO -. "reviews and merges on its own" .-> MERGE
```

`/wf:fix` works at any time, without a spec. `/wf:adr` records a decision whenever one is made. `/wf:design` and `/wf:verify-design` slot in before and during UI work.

### The review loop

`/wf:pr` does not hand you an unreviewed pull request:

1. Shows you the title and body, then pushes the branch and opens the PR as a **draft**.
2. Dispatches the `wf:reviewer` agent, which has never seen the code. It checks spec compliance, correctness, security at boundaries, test quality and convention drift, runs the project's checks itself, and assesses the PR's risk tier (T0, T1 or T2; the PR body's `## Risk` section declares it).
3. Fixes `HIGH` and `MED` findings, and only those, then asks for a re-review — at most two cycles. The re-review is narrow: it reads the fix commits; what they broke blocks as usual, and a defect that was already there blocks only when `HIGH`.
4. Marks the PR **ready** on `PASS`; `LOW` nits are listed, never fixed in a fix cycle, and never block. A security-sensitive diff gets the built-in `/security-review` first, and its `HIGH` and `MED` findings block the same way, within the same two cycles. If the loop does not converge, the PR stays a draft and you get the findings. A T2 PR (security triggers, migrations, CI/CD and infra, public contracts, shared core modules, anything hard to reverse) is reported as "T2: a human merges": no blanket merge authorization covers it. [Risk-tiered review →](docs/TRUNK_BASED_WORKFLOW.md#risk-tiered-review)

## Skills

### Plan

| Skill | Produces |
|---|---|
| `/wf:prd` | `docs/PRD.md` — an interview-driven product requirements document |
| `/wf:architecture` | `docs/ARCHITECTURE.md` — the system (components, data flow, stack, deployment) and how it is engineered (testing strategy, replayable user flows, dev environment, CI/CD) |
| `/wf:threat-model` | `docs/THREAT_MODEL.md` — a STRIDE-style threat model |
| `/wf:adr [title]` | `docs/adr/NNNN-<slug>.md` — an architecture decision record |
| `/wf:roadmap` | `docs/roadmap/NNN_<phase>.md` — a phased roadmap, one file per phase. Asks whether to file GitHub milestones and issues and, once the roadmap is on the trunk branch, hands off to `/wf:issues` |
| `/wf:spec <feature>` | `docs/specs/NNN_<feature>.md` — a spec with verification criteria and replayable acceptance scenarios for observable behavior, sliced when it is more than one concern (the check triggers at ~1,000 source lines or ~40 files); each slice carries a risk tier |
| `/wf:issues <roadmap or spec>` | GitHub milestones and issues — one milestone per phase, one issue per task or slice, with the execution waves planned (what can run in parallel) and shared-file sequencing flagged |

### Design

| Skill | Does |
|---|---|
| `/wf:design [flow]` | Design system, brand guide and screens in Paper (needs the Paper MCP) |
| `/wf:verify-design [page]` | Diffs the running UI against the Paper artboards in a real browser, fixes mismatches, and records evidence for the changed flow (needs the Paper and Playwright MCPs) |

### Build

| Skill | Does |
|---|---|
| `/wf:feature <spec>` | Implements one spec or slice with focused tests, replays the relevant user path, runs checks, and stops at the working tree. `--commit` also commits; `--pr` also opens the PR and runs its review |
| `/wf:fix <description or issue>` | Root-cause diagnosis, minimal fix, and evidence the reported scenario now passes |
| `/wf:setup-verification [flow]` | Runs one user flow with existing tools, then adds the proven replay recipe to the project’s docs for reuse |
| `/wf:verify <spec or flow>` | Replays the decisive scenario through the user’s real entry point and reports `PASS`, `FAIL`, or `BLOCKED` with evidence |
| `/wf:autopilot [roadmap or phase file]` | Delivers a roadmap, a phase (`--phase <NNN>`) or a GitHub milestone (`--milestone <N>`): each task is developed in a worktree, verified through the real entry point, and reviewed in a fresh context. Authorized merges are pinned to the reviewed PR head and require a repository-enforced target. T2 (high-risk) PRs are parked for your merge; `--supervised` leaves every PR open for you; `--dry-run` prints the plan. Schedules a one-shot resume after a usage-limit reset. Runs only when you type it |
| `/wf:new-project <name> [stack]` | Scaffolds a new repo: `CLAUDE.md` with the real commands, Makefile with lint and test targets, lint-on-edit hook, secret-scanning pre-commit, a free GitHub Actions CI workflow, docs skeleton. Refuses a non-empty directory unless you confirm. Runs only when you type it |

### Ship

| Skill | Does |
|---|---|
| `/wf:commit` | Splits the working tree into logical conventional commits. Local only |
| `/wf:pr [--draft] [--no-review]` | Opens a draft PR, has `wf:reviewer` replay the decisive scenario and review the commit, fixes findings, then marks the reviewed head ready |

> [!NOTE]
> There is no review skill. To review someone else's branch or PR, use Claude Code's built-in `/code-review`; for a security pass, the built-in `/security-review`.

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
<summary><strong>The reviewer agent</strong></summary>

<br/>

`wf:reviewer` reviews a branch diff against its spec: spec compliance, correctness, security at boundaries, test quality, convention drift. It is read-only, runs the project's checks itself rather than trusting the writer's output, and returns `PASS` or `FIX_REQUIRED` with `HIGH` / `MED` / `LOW` findings and a `RISK` line, the tier (`T0`, `T1`, `T2`) it assesses from the diff; the dispatcher takes the higher of the declared and assessed tier, and for T2 it also checks failure modes, rollback and the callers of changed contracts. `/wf:pr` and `/wf:autopilot` dispatch it. It runs on Opus at high effort, and the orchestrating session should be on Opus too; the writers `/wf:autopilot` dispatches run on Sonnet for T0 and T1 tasks and on Opus for T2, always dispatched at medium effort so they do not inherit the session's (a Sonnet writer whose PR needs a second fix cycle is replaced by an Opus one), and `/wf:feature` run directly writes on the session's model.

</details>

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
├── skills/<name>/SKILL.md     # The 17 skills
├── skills/<name>/agents/openai.yaml  # Codex invocation policy for explicit-only skills
├── skills/<name>/references/  # Templates and per-stack detail a skill reads only when needed
├── agents/reviewer.md         # The reviewer agent
├── hooks/                     # Guardrail hook: hooks.json and guard.sh
├── dotfiles/CLAUDE.md         # Global conventions (symlinked to ~/.claude/CLAUDE.md)
├── settings.example.json      # Seed for your untracked settings.json
├── install.sh / uninstall.sh  # Symlink the two personal files above (--codex: AGENTS.md and the Codex reviewer agent)
├── extras/                    # Opt-in personal skills (./install.sh --extra)
├── evals/                     # Local-only plugin eval cases (docs/SKILL_QUALITY.md); never run in CI
├── CLAUDE.md                  # Rules for working IN this repo (not installed)
├── tests/                     # Offline CI checks and the local pr_ready_test.sh regression
├── .github/                   # workflows/ci.yml, issue templates, PR template
└── docs/
    ├── TRUNK_BASED_WORKFLOW.md
    └── SKILL_QUALITY.md
```

The repo-root `CLAUDE.md` holds the rules for working inside this repo. It is not the global one and is not installed.

</details>

<details>
<summary><strong>Modifying the toolkit</strong></summary>

<br/>

Edit the sources in this repo, never the installed copies. To try a change before publishing it, load the working tree as the plugin for one session:

```bash
claude --plugin-dir /path/to/ai-workflow
```

`claude plugin validate .` checks the manifests and every skill and agent definition. CI runs it alongside shellcheck, the installer test and the link check; [CONTRIBUTING](CONTRIBUTING.md#ci) lists the commands to run them locally. `dotfiles/CLAUDE.md` is symlinked, so edits to it apply immediately.

</details>

## Documentation

| Document | About |
|---|---|
| [Trunk-Based Workflow](docs/TRUNK_BASED_WORKFLOW.md) | Why and how the toolkit enforces trunk-based development — rules, recipes, FAQ |
| [Skill Quality](docs/SKILL_QUALITY.md) | Rule placement, acceptance evidence, the live PR replay, and opt-in skill evals |
| [Changelog](CHANGELOG.md) | What changed in each version |
| [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Code of Conduct](CODE_OF_CONDUCT.md) | Project policies |

**Related:** [claude-code-mods](https://github.com/rafagomes/claude-code-mods) — optional mods for the Claude Code interface (`english-coach`, `toolbar`) and the status line that used to ship here, installed separately.

## License

[MIT](LICENSE) — Rafa Gomes

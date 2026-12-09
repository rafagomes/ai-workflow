#!/usr/bin/env python3
"""Offline check of Gemini CLI and Antigravity packaging: manifests, hooks, commands, skills.

Standard library only (Python 3.11+ for tomllib). Run from anywhere:
    python3 -I tests/check_gemini.py [root]
The optional root (default: the repository) lets tests point it at a broken copy.
"""
import json
import re
import sys
import tomllib
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
errors = []

AGY_ALLOWED_KEYS = {
    "name",
    "displayName",
    "description",
    "logo",
    "suggestedPrompts",
    "author",
    "homepage",
    "repository",
    "disabled",
}
GEMINI_MODELS = ("gemini-4-carbon", "gemini-4-neon", "gemini-4-hydrogen")


def err(msg):
    errors.append(msg)


def load_json(path):
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        err(f"{path.relative_to(ROOT)}: not valid JSON ({e})")
        return None
    if not isinstance(data, dict):
        err(f"{path.relative_to(ROOT)}: top level must be an object")
        return None
    return data


def need_str(data, keys, where):
    for k in keys:
        if not isinstance(data.get(k), str) or not data[k].strip():
            err(f"{where}: missing or empty string field '{k}'")


def inside(root, rel):
    """Resolve a relative path under root; None when absolute or escaping root."""
    if not isinstance(rel, str) or not rel.strip() or Path(rel).is_absolute():
        return None
    p = (root / rel).resolve()
    return p if p == root or root in p.parents else None


def latest_released_version(changelog_path):
    if not changelog_path.is_file():
        return None
    text = changelog_path.read_text(encoding="utf-8")
    for line in text.splitlines():
        m = re.match(r"^##\s+\[(\d+\.\d+\.\d+)\](?:\s+-|$)", line.strip())
        if m:
            return m.group(1)
    return None


def check_gemini_extension():
    path = ROOT / "gemini-extension.json"
    if not path.is_file():
        err("gemini-extension.json: missing")
        return
    data = load_json(path)
    if not data:
        return
    need_str(data, ["name", "version", "description", "contextFileName"], "gemini-extension.json")
    if data.get("name") and data["name"] != "wf":
        err(f"gemini-extension.json: expected name 'wf', got '{data['name']}'")
    ver = data.get("version")
    if isinstance(ver, str):
        if not re.match(r"^\d+\.\d+\.\d+$", ver):
            err(f"gemini-extension.json: version '{ver}' must be X.Y.Z")
        else:
            expected = latest_released_version(ROOT / "CHANGELOG.md")
            if expected and ver != expected:
                err(f"gemini-extension.json: version '{ver}' differs from latest CHANGELOG release '{expected}'")
    ctx = data.get("contextFileName")
    if isinstance(ctx, str):
        target = inside(ROOT, ctx)
        if target is None or not target.is_file():
            err(f"gemini-extension.json: contextFileName '{ctx}' does not resolve to a file inside the repo")


def check_antigravity_plugin():
    path = ROOT / ".antigravity-plugin" / "plugin.json"
    if not path.is_file():
        err(".antigravity-plugin/plugin.json: missing")
        return
    data = load_json(path)
    if not data:
        return
    need_str(data, ["name", "description"], ".antigravity-plugin/plugin.json")
    if data.get("name") and data["name"] != "wf":
        err(f".antigravity-plugin/plugin.json: expected name 'wf', got '{data['name']}'")
    if "version" in data:
        err(".antigravity-plugin/plugin.json: must not set 'version' (the version lives in CHANGELOG.md)")
    unknown = set(data.keys()) - AGY_ALLOWED_KEYS
    if unknown:
        err(f".antigravity-plugin/plugin.json: unsupported top-level keys: {sorted(unknown)}")
    prompts = data.get("suggestedPrompts")
    if prompts is not None:
        if not isinstance(prompts, list) or not (1 <= len(prompts) <= 3) or not all(
            isinstance(p, str) and p.strip() for p in prompts
        ):
            err(".antigravity-plugin/plugin.json: suggestedPrompts must be a list of 1-3 non-empty strings")


def check_hooks():
    agy_hooks = ROOT / "hooks.json"
    if not agy_hooks.is_file():
        err("hooks.json: missing")
    else:
        data = load_json(agy_hooks)
        if data is not None:
            guard = data.get("wf-guard")
            if not isinstance(guard, dict) or not isinstance(guard.get("PreToolUse"), list) or not guard["PreToolUse"]:
                err("hooks.json: must define wf-guard.PreToolUse")
            else:
                entry = guard["PreToolUse"][0]
                matcher = entry.get("matcher") if isinstance(entry, dict) else None
                hooks = entry.get("hooks") if isinstance(entry, dict) else None
                cmd = hooks[0].get("command") if isinstance(hooks, list) and hooks and isinstance(hooks[0], dict) else ""
                if matcher != "run_command" or "./hooks/guard.sh" not in str(cmd):
                    err("hooks.json: wf-guard.PreToolUse[0] must match 'run_command' and invoke ./hooks/guard.sh")

    gem_hooks = ROOT / "hooks" / "gemini-hooks.json"
    if not gem_hooks.is_file():
        err("hooks/gemini-hooks.json: missing")
    else:
        data = load_json(gem_hooks)
        if data is not None:
            before = data.get("hooks", {}).get("BeforeTool") if isinstance(data.get("hooks"), dict) else None
            if not isinstance(before, list) or not before:
                err("hooks/gemini-hooks.json: must define hooks.BeforeTool")
            else:
                entry = before[0]
                matcher = entry.get("matcher") if isinstance(entry, dict) else None
                hooks = entry.get("hooks") if isinstance(entry, dict) else None
                cmd = hooks[0].get("command") if isinstance(hooks, list) and hooks and isinstance(hooks[0], dict) else ""
                if matcher != "run_shell_command" or "hooks/guard.sh" not in str(cmd):
                    err("hooks/gemini-hooks.json: hooks.BeforeTool[0] must match 'run_shell_command' and invoke hooks/guard.sh")


def check_commands_and_skills():
    skills = sorted((ROOT / "skills").glob("*/SKILL.md"))
    if not skills:
        err("skills/: no SKILL.md found")
        return
    skill_names = {s.parent.name for s in skills}

    cmd_dir = ROOT / "commands" / "wf"
    if not cmd_dir.is_dir():
        err("commands/wf/: directory missing")
        return
    toml_files = sorted(cmd_dir.glob("*.toml"))
    toml_names = {p.stem for p in toml_files}

    missing = sorted(skill_names - toml_names)
    extra = sorted(toml_names - skill_names)
    if missing:
        err(f"commands/wf/: missing command wrapper(s) for skills: {missing}")
    if extra:
        err(f"commands/wf/: orphan command wrapper(s) with no matching skill: {extra}")

    for p in toml_files:
        rel = str(p.relative_to(ROOT))
        try:
            data = tomllib.loads(p.read_text(encoding="utf-8"))
        except (OSError, tomllib.TOMLDecodeError) as e:
            err(f"{rel}: invalid TOML ({e})")
            continue
        need_str(data, ["description", "prompt"], rel)
        prompt = data.get("prompt")
        if isinstance(prompt, str):
            expected_ref = f"skills/{p.stem}/SKILL.md"
            if expected_ref not in prompt:
                err(f"{rel}: prompt must reference '{expected_ref}'")
            if "{{args}}" not in prompt:
                err(f"{rel}: prompt must include '{{{{args}}}}'")

    all_skills = list(skills) + sorted((ROOT / "extras" / "skills").glob("*/SKILL.md"))
    for s in all_skills:
        rel = str(s.relative_to(ROOT))
        lines = s.read_text(encoding="utf-8").splitlines()
        rec_lines = [line for line in lines if "**Recommended model:**" in line]
        if not rec_lines:
            err(f"{rel}: missing '**Recommended model:**' line")
            continue
        rec = rec_lines[0]
        if "Gemini" not in rec or not any(m in rec for m in GEMINI_MODELS):
            err(f"{rel}: '**Recommended model:**' must include a Gemini 4 model ({', '.join(GEMINI_MODELS)})")


def main():
    check_gemini_extension()
    check_antigravity_plugin()
    check_hooks()
    check_commands_and_skills()


main()
if errors:
    for e in errors:
        print("FAIL:", e, file=sys.stderr)
    sys.exit(1)
print("check_gemini: ok")

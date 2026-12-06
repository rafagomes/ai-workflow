#!/usr/bin/env bash
# Local regression for the draft-to-ready transition. Run from any directory.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export PR_FIXTURE="$sandbox/pr"
export GH_FIXTURE_MODE=normal
export PATH="$sandbox:$PATH"

cat > "$sandbox/gh" <<'FAKE'
#!/usr/bin/env bash
set -eu
[[ $1 == pr && $3 == 42 ]]
IFS=$'\t' read -r head draft state < "$PR_FIXTURE"
case "$2" in
    view) cat "$PR_FIXTURE" ;;
    ready)
        case "${4:-}" in
            --undo) draft=true ;;
            '')
                draft=false
                if [[ $GH_FIXTURE_MODE == advance-on-ready ]]; then
                    head=cccccccccccccccccccccccccccccccccccccccc
                fi
                ;;
            *) exit 2 ;;
        esac
        printf '%s\t%s\t%s\n' "$head" "$draft" "$state" > "$PR_FIXTURE"
        ;;
    *) exit 2 ;;
esac
FAKE
chmod +x "$sandbox/gh"

old=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
current=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
printf '%s\ttrue\tOPEN\n' "$current" > "$PR_FIXTURE"
status=0
bash "$root/skills/pr/scripts/ready.sh" 42 "$old" > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 3 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: expected stale evidence to leave the PR in draft (exit 3), got %s\n' "$status" >&2
    exit 1
fi
bash "$root/skills/pr/scripts/ready.sh" 42 "$current"
[[ $(cut -f2 "$PR_FIXTURE") == false ]]

# A push between the first read and GitHub's ready mutation must restore draft.
printf '%s\ttrue\tOPEN\n' "$current" > "$PR_FIXTURE"
status=0
GH_FIXTURE_MODE=advance-on-ready bash "$root/skills/pr/scripts/ready.sh" 42 "$current" > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 3 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: expected a concurrent push to restore draft (exit 3), got %s\n' "$status" >&2
    exit 1
fi
printf 'pr_ready_test: stale head, reviewed head and concurrent push passed\n'

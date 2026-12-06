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
if [[ $1 == api ]]; then
    [[ $2 == graphql ]]
    if [[ -n ${GH_FIXTURE_TIP:-} ]]; then
        printf '%s\n' "$GH_FIXTURE_TIP"
    else
        cut -f1 "$PR_FIXTURE"
    fi
    exit 0
fi
[[ $1 == pr && $3 == 42 && $4 == --repo && $5 == rafagomes/ai-workflow ]]
IFS=$'\t' read -r head draft state base branch source_repo < "$PR_FIXTURE"
case "$2" in
    view)
        if [[ $GH_FIXTURE_MODE != unreadable-on-ready || $draft == true ]]; then
            cat "$PR_FIXTURE"
        fi
        ;;
    ready)
        case "${6:-}" in
            --undo) draft=true ;;
            '')
                draft=false
                if [[ $GH_FIXTURE_MODE == advance-on-ready ]]; then
                    head=cccccccccccccccccccccccccccccccccccccccc
                fi
                ;;
            *) exit 2 ;;
        esac
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$head" "$draft" "$state" "$base" "$branch" "$source_repo" > "$PR_FIXTURE"
        ;;
    *) exit 2 ;;
esac
FAKE
chmod +x "$sandbox/gh"

transition() {
    bash "$root/skills/pr/scripts/ready.sh" "$1" rafagomes/ai-workflow 42 main "${3-rafagomes/ai-workflow}" feat/example "$2"
}

old=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
current=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
printf '%s\ttrue\tOPEN\tmain\tfeat/example\trafagomes/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
transition ready "$old" > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 3 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: expected stale evidence to leave the PR in draft (exit 3), got %s\n' "$status" >&2
    exit 1
fi
transition ready "$current"
[[ $(cut -f2 "$PR_FIXTURE") == false ]]

# A push between the first read and GitHub's ready mutation must restore draft.
printf '%s\ttrue\tOPEN\tmain\tfeat/example\trafagomes/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
GH_FIXTURE_MODE=advance-on-ready transition ready "$current" > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 3 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: expected a concurrent push to restore draft (exit 3), got %s\n' "$status" >&2
    exit 1
fi
printf '%s\tfalse\tOPEN\tmain\tfeat/example\trafagomes/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
transition check "$old" > "$sandbox/output" 2>&1 || status=$?
[[ $status == 3 && $(cut -f2 "$PR_FIXTURE") == true ]]

printf '%s\ttrue\tOPEN\trelease\tfeat/example\trafagomes/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
transition ready "$current" > "$sandbox/output" 2>&1 || status=$?
[[ $status == 1 && $(cut -f2 "$PR_FIXTURE") == true ]]

printf '%s\ttrue\tOPEN\tmain\tfeat/example\trafagomes/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
GH_FIXTURE_MODE=unreadable-on-ready transition ready "$current" > "$sandbox/output" 2>&1 || status=$?
[[ $status == 1 && $(cut -f2 "$PR_FIXTURE") == true ]]

printf '%s\ttrue\tOPEN\tmain\tfeat/example\tcontributor/ai-workflow\n' "$current" > "$PR_FIXTURE"
status=0
transition ready "$current" other-user/ai-workflow > "$sandbox/output" 2>&1 || status=$?
[[ $status == 1 && $(cut -f2 "$PR_FIXTURE") == true ]]
transition ready "$current" contributor/ai-workflow
[[ $(cut -f2 "$PR_FIXTURE") == false ]]

printf '%s\ttrue\tOPEN\tmain\tfeat/example\t\n' "$current" > "$PR_FIXTURE"
status=0
transition ready "$current" '' > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 2 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: an empty source repository must leave the PR in draft\n' >&2
    exit 1
fi

# The pushed ref can update before GitHub refreshes the PR's head projection.
printf '%s\ttrue\tOPEN\tmain\tfeat/example\trafagomes/ai-workflow\n' "$old" > "$PR_FIXTURE"
status=0
GH_FIXTURE_TIP=$current transition ready "$old" > "$sandbox/output" 2>&1 || status=$?
if [[ $status != 3 || $(cut -f2 "$PR_FIXTURE") != true ]]; then
    cat "$sandbox/output" >&2
    printf 'pr_ready_test: a pushed tip ahead of the PR view must leave the PR in draft\n' >&2
    exit 1
fi

printf 'pr_ready_test: reviewed head, stale evidence, changed scope and uncertain mutation passed\n'

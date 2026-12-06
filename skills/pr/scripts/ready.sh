#!/usr/bin/env bash
# Mark an open PR ready only after checking the revision the reviewer read.
set -euo pipefail

if [[ $# != 2 || $1 == -* || ! $2 =~ ^[0-9a-f]{40}$ ]]; then
    printf 'Usage: bash ready.sh <pr-number-or-url> <reviewed-sha>\n' >&2
    exit 2
fi
pr=$1
reviewed=$2

read_pr() {
    gh pr view "$pr" --json headRefOid,isDraft,state --jq '[.headRefOid, .isDraft, .state] | @tsv'
}

snapshot=$(read_pr)
IFS=$'\t' read -r head draft state <<< "$snapshot"
if [[ $state != OPEN || ( $draft != true && $draft != false ) ]]; then
    printf 'Cannot mark PR %s ready: expected an open PR.\n' "$pr" >&2
    exit 1
fi
if [[ $head != "$reviewed" ]]; then
    printf 'PR %s is at %s; fresh review required (previously reviewed %s).\n' "$pr" "$head" "$reviewed" >&2
    exit 3
fi
if [[ $draft == false ]]; then
    printf 'PR %s is already ready at %s.\n' "$pr" "$reviewed"
    exit 0
fi

# GitHub's ready mutation has no expected-head parameter. Recheck immediately.
if gh pr ready "$pr" >/dev/null && snapshot=$(read_pr); then
    IFS=$'\t' read -r head draft state <<< "$snapshot"
    if [[ $state == OPEN && $head == "$reviewed" && $draft == false ]]; then
        printf 'PR %s is ready at %s.\n' "$pr" "$reviewed"
        exit 0
    fi
    if [[ $state == OPEN && $head != "$reviewed" ]]; then
        if [[ $draft == true ]] || gh pr ready "$pr" --undo >/dev/null; then
            printf 'PR %s returned to draft; fresh review required for %s.\n' "$pr" "$head" >&2
            exit 3
        fi
    fi
else
    # The mutation may have reached GitHub even when the response failed.
    if gh pr ready "$pr" --undo >/dev/null; then
        printf 'PR %s returned to draft because readiness could not be verified.\n' "$pr" >&2
        exit 1
    fi
fi
printf 'Could not verify readiness or restore draft for PR %s; check its state on GitHub.\n' "$pr" >&2
exit 1

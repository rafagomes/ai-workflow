#!/usr/bin/env bash
# Check the live GitHub PR against the scope and exact revision of its review.
set -euo pipefail

if [[ $# != 7 || ! $1 =~ ^(ready|check)$ || -z $2 || $2 == -* || ! $3 =~ ^[1-9][0-9]*$ ||
      -z $4 || ! $5 =~ ^[[:alnum:]_.-]+/[[:alnum:]_.-]+$ || -z $6 || ! $7 =~ ^[0-9a-f]{40}$ ]]; then
    printf 'Usage: bash ready.sh <ready|check> <repo> <pr-number> <base> <head-repo> <branch> <reviewed-sha>\n' >&2
    exit 2
fi
operation=$1 repo=$2 pr=$3 base=$4 head_repo=$5 branch=$6 reviewed=$7

read_pr() {
    local snapshot
    head='' draft='' state='' target='' source='' source_repo=''
    snapshot=$(gh pr view "$pr" --repo "$repo" --json headRefOid,isDraft,state,baseRefName,headRefName,headRepository \
        --jq '[.headRefOid, .isDraft, .state, .baseRefName, .headRefName, .headRepository.nameWithOwner] | @tsv') || return 1
    IFS=$'\t' read -r head draft state target source source_repo <<< "$snapshot"
    [[ $head =~ ^[0-9a-f]{40}$ && $state == OPEN && ( $draft == true || $draft == false ) ]]
}

in_scope() {
    [[ $target == "$base" && $source == "$branch" && $source_repo == "$head_repo" ]]
}

restore_draft() {
    gh pr ready "$pr" --repo "$repo" --undo >/dev/null && read_pr && [[ $draft == true ]]
}

stale_review() {
    printf 'PR #%s is draft at %s; fresh review required (previously reviewed %s).\n' "$pr" "$head" "$reviewed" >&2
    exit 3
}

if ! read_pr || ! in_scope; then
    printf 'Could not verify an open PR #%s from %s:%s to %s in %s.\n' "$pr" "$head_repo" "$branch" "$base" "$repo" >&2
    exit 1
fi
if [[ $head != "$reviewed" ]]; then
    if [[ $draft == true ]] || restore_draft; then
        stale_review
    fi
    printf 'PR #%s has a stale review and draft could not be confirmed. Check GitHub.\n' "$pr" >&2
    exit 1
fi
if [[ $operation == check || $draft == false ]]; then
    printf 'PR #%s matches the reviewed scope and head %s.\n' "$pr" "$reviewed"
    exit 0
fi

# GitHub's ready mutation has no expected-head parameter. Recheck immediately.
if gh pr ready "$pr" --repo "$repo" >/dev/null && read_pr && in_scope && [[ $head == "$reviewed" && $draft == false ]]; then
    printf 'PR #%s is ready at %s.\n' "$pr" "$reviewed"
    exit 0
fi

# A failed response may still have reached GitHub. Confirm any rollback.
if restore_draft; then
    if in_scope && [[ $head != "$reviewed" ]]; then
        stale_review
    fi
    printf 'PR #%s returned to draft because readiness could not be verified.\n' "$pr" >&2
else
    printf 'Could not verify readiness or restore draft for PR #%s. Check GitHub.\n' "$pr" >&2
fi
exit 1

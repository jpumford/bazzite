#!/usr/bin/env bash
set -euo pipefail

branch=jpumford-changes

if (( $# != 1 )); then
    printf 'Usage: %s <Bazzite release tag>\n' "${0##*/}" >&2
    exit 2
fi

new_tag=$1
if [[ ! $new_tag =~ ^((testing|unstable)-)?[0-9]+\.[0-9]{8}(\.[0-9]+)?$ ]]; then
    printf 'Invalid Bazzite release tag: %s\n' "$new_tag" >&2
    exit 2
fi

# Use the nearest release on the branch's main line so subsequent runs
# recognize the new base and ignore custom tags on the replayed commits.
old_tag=$(git describe --tags --first-parent --abbrev=0 \
    --match '[0-9]*.[0-9]*' \
    --match 'testing-[0-9]*.[0-9]*' \
    --match 'unstable-[0-9]*.[0-9]*' \
    --exclude '*.*[!0-9.]*' \
    "refs/heads/$branch")
old_base=$(git rev-parse --verify "refs/tags/$old_tag^{commit}")

new_ref="refs/tags/$new_tag"
if ! git show-ref --verify --quiet "$new_ref"; then
    git fetch --no-tags upstream "$new_ref:$new_ref"
fi
new_base=$(git rev-parse --verify "$new_ref^{commit}")

if [[ $old_base == "$new_base" ]]; then
    printf '%s is already based on %s.\n' "$branch" "$new_tag"
    exit 0
fi

printf 'Rebasing %s from %s onto %s.\n' "$branch" "$old_tag" "$new_tag"
exec git rebase --no-update-refs --onto "$new_base" "$old_base" "$branch"

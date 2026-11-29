#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
dest=${1:?Provide a destination for the third-party source checkouts}
mkdir -p "$dest"
dest=$(cd -- "$dest" && pwd)
while IFS=$'\t' read -r component upstream revision; do
    [[ $component == component ]] && continue
    slug=${component// /-}
    target="$dest/$slug"
    [[ ! -e $target ]] || { echo "Destination already exists: $target" >&2; exit 1; }
    git init -q "$target"
    git -C "$target" remote add origin "$upstream"
    git -C "$target" fetch --depth=1 origin "$revision"
    [[ $(git -C "$target" rev-parse FETCH_HEAD) == "$revision" ]]
    git -C "$target" checkout -q --detach FETCH_HEAD
done < "$root/jammy/docs/SOURCE-REFERENCES.tsv"

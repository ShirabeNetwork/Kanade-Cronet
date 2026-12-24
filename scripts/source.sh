#!/usr/bin/env bash
# Fetch the pinned source into a directory and apply patches/ to it.
#
#   scripts/source.sh <directory>
set -euo pipefail

target=${1:?usage: scripts/source.sh <directory>}
root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=../UPSTREAM
. "$root/UPSTREAM"

mkdir -p "$target"
cd "$target"
git init -q
git config core.autocrlf false
git config core.longpaths true
# Asking for a commit by its hash makes git check every byte against it.
git rev-parse -q --verify "$commit^{commit}" >/dev/null ||
    git fetch -q --depth 1 "$repository" "$commit"
git checkout -q --force "$commit"
[ "$(cat CHROMIUM_VERSION)" = "$chromium" ]
for patch in "$root"/patches/*.patch; do
    echo "applying ${patch##*/}"
    git apply "$patch"
done

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(sed -n 's/^# version: //p' plugin.rb)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
mkdir -p dist
artifact="spamtroll-discourse-${version}.tar.gz"
# git archive reads HEAD only, so uncommitted changes are NOT in the artifact.
# Record the exact tree hash (plus a -dirty marker) alongside the artifact.
head_sha="$(git rev-parse HEAD)"
tree_state="clean"
if [[ -n "$(git status --porcelain)" ]]; then
  tree_state="dirty"
  printf '%s\n' "build.sh: working tree is dirty; uncommitted changes are excluded from dist/$artifact (built from HEAD $head_sha)" >&2
fi
git archive --format=tar --prefix=spamtroll-discourse/ HEAD \
  plugin.rb lib config README.md LICENSE CHANGELOG.md PUBLICATION.md | gzip -n > "dist/$artifact"
(cd dist && shasum -a 256 "$artifact" > "$artifact.sha256")
printf 'commit %s (%s)\n' "$head_sha" "$tree_state" > "dist/$artifact.build-info"
printf '%s\n' "dist/$artifact"

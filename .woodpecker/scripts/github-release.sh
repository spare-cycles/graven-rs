#!/usr/bin/env bash
# Tags the commit and creates the GitHub release v<version> with the CHANGELOG.md section as notes, unless the
# release exists already. release_token (fine-grained PAT: tag push, releases) is the only secret here, and
# nothing but git and gh runs. A DRY_RUN run checks write access with `git push --dry-run` and creates nothing.
set -euo pipefail
. .woodpecker/scripts/lib.sh
: "${GH_TOKEN:?the release_token secret is empty}"
version="$(cat .ci/version)"
tag="v$version"

command -v gh >/dev/null || { apt-get update -qq && apt-get install -y -qq gh >/dev/null; }
awk -v v="$version" '$0 == "## " v { p = 1; next } /^## / { p = 0 } p' CHANGELOG.md > .ci/notes.md

if dry_run; then
  git -c core.hooksPath=/dev/null push --dry-run "$(authed_url "$GH_TOKEN")" "HEAD:refs/tags/$tag-dryrun"
  echo "dry run: would create release $tag with these notes:"
  cat .ci/notes.md
  exit 0
fi
if gh release view "$tag" --repo "$CI_REPO" >/dev/null 2>&1; then
  echo "release $tag already exists"
  exit 0
fi
gh release create "$tag" --repo "$CI_REPO" --target "$CI_COMMIT_SHA" --title "$tag" --notes-file .ci/notes.md

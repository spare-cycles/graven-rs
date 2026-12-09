#!/usr/bin/env bash
# Decides what the release workflow does, with no secret in reach: writes .ci/version (the Cargo.toml version)
# and .ci/publish (`true` when crates.io lacks that version). A DRY_RUN run always plans a publish, so the dry
# publish path runs even when the version is already out.
set -euo pipefail
. .woodpecker/scripts/lib.sh
mkdir -p .ci

if [ "$CI_PIPELINE_EVENT" = manual ] && ! dry_run && ! publish_only; then
  echo "FATAL: a manual run needs DRY_RUN=1 or PUBLISH_ONLY=1" >&2
  exit 1
fi
if ! dry_run && [ "$CI_COMMIT_BRANCH" != main ]; then
  echo "FATAL: a real release runs on branch main (this is $CI_COMMIT_BRANCH); use DRY_RUN=1 elsewhere" >&2
  exit 1
fi

id="$(cargo pkgid)"
version="${id##*[#@]}"
echo "Cargo.toml version: $version"
printf '%s' "$version" > .ci/version

status="$(curl -s -o /dev/null -w '%{http_code}' -A 'graven-rs CI (https://github.com/spare-cycles/graven-rs)' "https://crates.io/api/v1/crates/graven-rs/$version")"
case "$status" in
  200) echo "crates.io has graven-rs $version"; published=true ;;
  404) echo "crates.io lacks graven-rs $version"; published=false ;;
  *) echo "FATAL: crates.io answered $status for graven-rs $version" >&2; exit 1 ;;
esac
if dry_run || [ "$published" = false ]; then
  printf true > .ci/publish
else
  printf false > .ci/publish
fi
awk -v v="$version" '$0 == "## " v { found = 1 } END { exit !found }' CHANGELOG.md || echo "WARNING: CHANGELOG.md has no '## $version' section: the GitHub release will have empty notes" >&2
echo "publish: $(cat .ci/publish)"

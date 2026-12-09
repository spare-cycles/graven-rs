#!/usr/bin/env bash
# Uploads the crate with crates_io_token, the only secret of this step. `--no-verify` keeps compilation out of
# it: build scripts of dependencies would otherwise run next to the token (the `verify package` step already
# built the packaged crate without any secret).
set -euo pipefail
. .woodpecker/scripts/lib.sh
: "${CARGO_REGISTRY_TOKEN:?the crates_io_token secret is empty}"
[ "$(cat .ci/publish)" = true ] || { echo "crates.io already has $(cat .ci/version): nothing to publish"; exit 0; }
if dry_run; then
  cargo publish --locked --no-verify --dry-run
  echo "dry run: nothing uploaded (cargo does not check the token on a dry run)"
else
  cargo publish --locked --no-verify
  echo "published graven-rs $(cat .ci/version)"
fi

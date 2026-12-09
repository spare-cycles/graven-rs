#!/usr/bin/env bash
# Uploads the crate with crates_io_token, the only secret of this step. `--no-verify` keeps compilation out of
# it: build scripts of dependencies would otherwise run next to the token (the `verify package` step already
# built the packaged crate without any secret).
set -euo pipefail
. .woodpecker/scripts/lib.sh
: "${CARGO_REGISTRY_TOKEN:?the crates_io_token secret is empty}"
# `cargo publish --dry-run` never contacts the registry with the token, so it accepts a bogus one: the token is proved by
# a real authenticated read (crates.io answers 403 to a bad or revoked token) before anything is uploaded.
status="$(curl -sS -o /dev/null -w '%{http_code}' -H "Authorization: $CARGO_REGISTRY_TOKEN" -H 'User-Agent: spare-cycles-ci' https://crates.io/api/v1/me)"
[ "$status" = 200 ] || { echo "FATAL: crates.io answered $status to the crates_io_token secret (GET /api/v1/me): it is expired, revoked or wrong" >&2; exit 1; }
echo "crates_io_token accepted by crates.io"
[ "$(cat .ci/publish)" = true ] || { echo "crates.io already has $(cat .ci/version): nothing to publish"; exit 0; }
if dry_run; then
  cargo publish --locked --no-verify --dry-run
  echo "dry run: nothing uploaded"
else
  cargo publish --locked --no-verify
  echo "published graven-rs $(cat .ci/version)"
fi

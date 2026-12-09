#!/usr/bin/env bash
# Every gate of the old GitHub `check` job, each run even when an earlier one failed.
set -euo pipefail
bash .woodpecker/scripts/rust-tools.sh

fail=0
gate() {
  printf '\n=== %s\n' "$*"
  "$@" || { echo "FAILED: $*" >&2; fail=1; }
}
gate cargo fmt --all --check
gate cargo clippy --all-targets --all-features -- -D warnings
gate env RUSTDOCFLAGS='-D warnings' cargo doc --no-deps --all-features
gate cargo nextest run --all-features
# Packaging problems (metadata, included files) surface here, not on main.
gate cargo package --locked --no-verify
exit "$fail"

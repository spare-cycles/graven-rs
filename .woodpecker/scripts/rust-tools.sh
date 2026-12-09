#!/usr/bin/env bash
# rustfmt and clippy for the image's toolchain, and cargo-nextest from its release tarball, checked against
# the published sha256. The rust image is x86_64 on the Linux agents; the hash below is that tarball's.
set -euo pipefail
NEXTEST=0.9.152
NEXTEST_SHA256=d039b43c3e0958441b6ad0a39c8884d018b3d2e8fb9928f209074b1100b5e17a
[ "$(uname -m)" = x86_64 ] || { echo "rust-tools.sh pins the x86_64 nextest tarball; this machine is $(uname -m)" >&2; exit 1; }

rustup component add rustfmt clippy

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/nextest.tar.gz" "https://github.com/nextest-rs/nextest/releases/download/cargo-nextest-$NEXTEST/cargo-nextest-$NEXTEST-x86_64-unknown-linux-gnu.tar.gz"
echo "$NEXTEST_SHA256  $tmp/nextest.tar.gz" | sha256sum -c -
tar -xzf "$tmp/nextest.tar.gz" -C "${CARGO_HOME:-/usr/local/cargo}/bin"
cargo --version
cargo fmt --version
cargo clippy --version
cargo nextest --version

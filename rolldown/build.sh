#!/bin/sh
# Builds Rolldown's native Node binding for linux/riscv64 from the official source tag.
# usage: build.sh <version>      (for example 1.5.1)
# Crates come from crates.io as pinned by the repository's Cargo.lock (--locked).
# --no-default-features leaves out mimalloc, which needs cmake to build; the system allocator
# is used instead.
set -eu
V="$1"
export PATH="$HOME/.cargo/bin:$PATH"
cd "$HOME/build/rolldown/src-$V"
cargo build --release --locked -p rolldown_binding --no-default-features
cp target/release/librolldown_binding.so "$HOME/build/rolldown/rolldown-binding.linux-riscv64-gnu.$V.node"
ls -l "$HOME/build/rolldown/rolldown-binding.linux-riscv64-gnu.$V.node"
echo "BUILD-OK $V"

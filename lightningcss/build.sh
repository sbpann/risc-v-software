#!/bin/sh
# Builds lightningcss's native Node binding for linux/riscv64 from the official source tag.
# Crates come from crates.io as pinned by the repository's Cargo.lock (--locked).
# The repository asks for Rust 1.96.0; the already installed 1.100.1 is used instead.
set -eu
V=1.33.0
export PATH="$HOME/.cargo/bin:$PATH" RUSTUP_TOOLCHAIN=1.100.1
cd "$HOME/build/lightningcss/src"
cargo build --release --locked -p lightningcss_node
cp target/release/liblightningcss_node.so "$HOME/build/lightningcss/lightningcss.linux-riscv64-gnu.$V.node"
ls -l "$HOME/build/lightningcss/lightningcss.linux-riscv64-gnu.$V.node"
echo "BUILD-OK lightningcss $V"

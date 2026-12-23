# Rolldown 1.5.1 native binding for linux/riscv64

Upstream: <https://github.com/rolldown/rolldown>. Licence: MIT.

Rolldown is the bundler inside Vite 8 and Vitest 5. It ships one prebuilt native binding per
platform and has none for riscv64: `@rolldown/binding-linux-riscv64-gnu` exists on npm only as
a 0.0.0 placeholder, so Vite and Vitest stop with "Cannot find native binding". 1.5.1 is the
version Vite 8.4.4 resolves.

**Status: built, working in tests, and published as the release
[`rolldown-binding-1.5.1`](../../../releases/tag/rolldown-binding-1.5.1).**

## Source

Unmodified official tag `v1.5.1`:

    https://github.com/rolldown/rolldown/archive/refs/tags/v1.5.1.tar.gz
    sha256 d7a7ab6866bb01cc432f12f4fd4863b72c3c669095f08e900f5f3a51d081bdd9

(The checksum of the archive as downloaded.)

## Build

Rust 1.100.1 (the repository's `rust-toolchain.toml`), installed with the official `rustup`
for `riscv64gc-unknown-linux-gnu`. See [`build.sh`](build.sh):

    cargo build --release --locked -p rolldown_binding --no-default-features
    cp target/release/librolldown_binding.so rolldown-binding.linux-riscv64-gnu.node

- `--locked`: crates exactly as pinned by upstream's `Cargo.lock`.
- `--no-default-features` leaves out mimalloc, which needs `cmake` to build; the system
  allocator is used. This is the one difference from how upstream builds its bindings.
- 24 minutes on the K3. Most of it is the last two crates: the release profile uses fat LTO
  and one codegen unit, so they compile on a single core.

Result: 22 MB.

## Using it

The binding and Rolldown's JavaScript must be the same version. Rolldown's loader accepts an
explicit path, which is the simplest way to use a self-built binding:

    export NAPI_RS_NATIVE_LIBRARY_PATH=/path/to/rolldown-binding.linux-riscv64-gnu.node

## Tested

With the Node.js build from [`../node/`](../node/) on the K3: Vitest 5.1.2 runs a small
package (36 tests) and a React app (1,236 tests) through it, and Vite 8.4.4 makes the app's
production builds. The builds also need lightningcss (see [`../lightningcss/`](../lightningcss/)).

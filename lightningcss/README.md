# lightningcss 1.33.0 native binding for linux/riscv64

Upstream: <https://github.com/parcel-bundler/lightningcss>. Licence: MPL-2.0.

lightningcss is the CSS minifier Vite 8 uses in production builds. It ships one prebuilt
native binding per platform and none for riscv64 (`lightningcss-linux-riscv64-gnu` is not on
npm), so `vite build` stops with
"Cannot find module '../lightningcss.linux-riscv64-gnu.node'".

**Status: built, working in tests, and published as the release
[`lightningcss-binding-1.33.0`](../../../releases/tag/lightningcss-binding-1.33.0).**

## Source

Unmodified official tag `v1.33.0`:

    https://github.com/parcel-bundler/lightningcss/archive/refs/tags/v1.33.0.tar.gz
    sha256 3197aa5188b66d0d1e5026cbc8b65c4c0c53fdc949f9ed497fe75df2d13f722a

(The checksum of the archive as downloaded.)

## Build

See [`build.sh`](build.sh):

    cargo build --release --locked -p lightningcss_node
    cp target/release/liblightningcss_node.so lightningcss.linux-riscv64-gnu.node

The repository asks for Rust 1.96.0; Rust 1.100.1, already installed for Rolldown, was used
and compiled it with three warnings and no errors. About 15 minutes on the K3. Result: 10.7 MB.

## Tested

With the Node.js build from [`../node/`](../node/) and the [Rolldown](../rolldown/) binding on
the K3: a React app's Vite 8.4.4 production builds complete (CSS minified through this
binding), and the two of its Vitest files that run such a build pass.

## Using it

lightningcss's loader first tries the package `lightningcss-linux-riscv64-gnu` and then the
file `lightningcss.linux-riscv64-gnu.node` next to its own `package.json`. Placing the built
file there (inside `node_modules/lightningcss/`) is enough for a trial.

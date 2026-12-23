# lightningcss 1.33.0 native binding for linux/riscv64

Upstream: <https://github.com/parcel-bundler/lightningcss>. Licence: MPL-2.0.

lightningcss is the CSS minifier Vite 8 uses in production builds. It ships one prebuilt
native binding per platform and none for riscv64 (`lightningcss-linux-riscv64-gnu` is not on
npm), so `vite build` stops with
"Cannot find module '../lightningcss.linux-riscv64-gnu.node'".

**Status: the build was still running when this page was written. Nothing is published or
tested yet.**

## Source

Unmodified official tag `v1.33.0`:

    https://github.com/parcel-bundler/lightningcss/archive/refs/tags/v1.33.0.tar.gz
    sha256 3197aa5188b66d0d1e5026cbc8b65c4c0c53fdc949f9ed497fe75df2d13f722a

(The checksum of the archive as downloaded.)

## Build

See [`build.sh`](build.sh):

    cargo build --release --locked -p lightningcss_node
    cp target/release/liblightningcss_node.so lightningcss.linux-riscv64-gnu.node

The repository asks for Rust 1.96.0; Rust 1.100.1, already installed for Rolldown, was used.

## Using it

lightningcss's loader first tries the package `lightningcss-linux-riscv64-gnu` and then the
file `lightningcss.linux-riscv64-gnu.node` next to its own `package.json`. Placing the built
file there (inside `node_modules/lightningcss/`) is enough for a trial.

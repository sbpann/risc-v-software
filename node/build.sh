#!/bin/sh
# Builds Node.js natively on this RISC-V machine from the official source archive,
# with the patches in ./patches applied to the source tree first (patch -p0).
#
# --v8-options makes --no-regexp-simd the default. Without it, V8's regular-expression
# compiler uses vector instructions when it detects them at run time and, on this processor,
# generates one that is rejected: "Illegal instruction" (npm hits it at once).
set -eu
V=v26.15.1
cd "$HOME/build/node/src"
./configure --prefix="$HOME/opt/node-$V" --v8-options="--no-regexp-simd"
make -j8
make install
"$HOME/opt/node-$V/bin/node" --version
echo BUILD-OK

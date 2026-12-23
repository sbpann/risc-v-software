#!/bin/sh
# Builds Node.js natively on this RISC-V machine from the official source archive.
set -eu
V=v26.15.1
cd "$HOME/build/node/src"
./configure --prefix="$HOME/opt/node-$V"
make -j8
make install
"$HOME/opt/node-$V/bin/node" --version
echo BUILD-OK

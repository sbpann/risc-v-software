#!/bin/sh
# The "proper" Node 26.15.1 build for riscv64 with GCC:
#   - local patches 0001-0003 (GCC build fixes) stay applied;
#   - local patch 0004 (no vectors unless VLEN is 128) is dropped;
#   - three upstream V8 commits are applied instead, the same three that Arch Linux RISC-V's nodejs package
#     backports (Arch carries further patches that are not used here; see README.md):
#       634bfd45  [riscv] Fix vector lmul calculation for RVV
#       cac8aa44  [riscv] Fix lmul calculation in SetSimd128Half for VLEN 256/512
#       def38dd3  [riscv] Replace JAL with AUIPC/JALR in lazy compile jump slots
#   - no --v8-options: regexp SIMD stays on, as upstream ships it.
# Installs into its own prefix, so the earlier build in ~/opt/node-v26.15.1 stays usable.
set -eu
V=v26.15.1
P="$HOME/opt/node-$V-upstreamfix"
cd "$HOME/build/node/src"
A=deps/v8/src/codegen/riscv/assembler-riscv.cc
cmp -s "$A" "$A.orig" || cp "$A.orig" "$A"
for n in v8-rvv-lmul v8-rvv-half-lmul v8-wasm-lazy-jump; do
  if patch -p1 -R --dry-run -s -d deps/v8 < "../upstream/$n.patch" >/dev/null 2>&1; then
    echo "already applied: $n"
  else
    patch -p1 -N -d deps/v8 < "../upstream/$n.patch"
  fi
done
./configure --prefix="$P"
make -j8
make install
"$P/bin/node" --version
"$P/bin/node" --v8-options | grep -m1 supports_wasm_simd || true
echo BUILD-OK

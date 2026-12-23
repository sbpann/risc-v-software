#!/bin/sh
# Builds Forgejo natively on this RISC-V machine, statically linked, with SQLite, from the official source archive.
set -eu
export PATH="$HOME/opt/go1.26.11/bin:$PATH" GOFLAGS=-mod=vendor GOTOOLCHAIN=local
export TAGS="bindata timetzdata sqlite sqlite_unlock_notify netgo osusergo"
export LDFLAGS="-linkmode external -extldflags -static"
cd "$HOME/build/forgejo/src"
make backend
cp gitea "$HOME/build/forgejo/forgejo-17.0.2-linux-riscv64"
echo BUILD-OK

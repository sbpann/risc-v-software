#!/bin/sh
# Builds the Forgejo runner natively on this RISC-V machine from the official source tag v13.3.0.
# Dependencies come through the Go module proxy with the checksum database on (Go defaults).
set -eu
export PATH="$HOME/opt/go1.26.11/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0
cd "$HOME/build/runner/src"
go mod verify
go build -trimpath -tags "netgo osusergo" -ldflags "-s -w -X code.forgejo.org/forgejo/runner/v13/internal/pkg/ver.version=v13.3.0" -o "$HOME/build/runner/forgejo-runner-13.3.0-linux-riscv64" .
echo BUILD-OK

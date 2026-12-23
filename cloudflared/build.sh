#!/bin/sh
# Builds cloudflared natively on this RISC-V machine from the official source tag.
# Dependencies come through the Go module proxy with the checksum database on (Go defaults).
set -eu
export PATH="$HOME/opt/go1.27.5/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0
cd "$HOME/build/cloudflared/src"
go mod verify
go build -trimpath -ldflags "-X main.Version=2026.12.2 -X main.BuildType=self-built-riscv64" -o "$HOME/build/cloudflared/cloudflared-2026.12.2-linux-riscv64" ./cmd/cloudflared
echo BUILD-OK

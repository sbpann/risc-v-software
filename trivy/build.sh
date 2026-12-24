#!/bin/sh
# Trivy for linux/riscv64 from the official source tag, unmodified. No riscv64 build is published.
set -eu
V=0.77.0
export PATH="$HOME/opt/go1.27.5/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0 GOFLAGS=-mod=readonly
cd "$HOME/build/trivy/src"
go version
go mod verify
go build -trimpath -ldflags "-s -w -X github.com/aquasecurity/trivy/pkg/version/app.ver=$V" -o "../trivy-$V-linux-riscv64" ./cmd/trivy
"../trivy-$V-linux-riscv64" --version
echo "BUILD-OK trivy $V"

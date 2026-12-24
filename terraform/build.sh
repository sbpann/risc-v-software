#!/bin/sh
# Terraform for linux/riscv64 from the official source tag, unmodified. HashiCorp publishes no
# riscv64 build. version.dev=no as in upstream release builds: without it the binary calls itself
# "1.16.7-dev", which the exact required_version in versions.tf refuses.
set -eu
V=1.16.7
export PATH="$HOME/opt/go1.27.5/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0 GOFLAGS=-mod=readonly
cd "$HOME/build/terraform/src"
go version
go mod verify
go build -trimpath -ldflags "-s -w -X github.com/hashicorp/terraform/version.dev=no" -o "../terraform-$V-linux-riscv64" .
"../terraform-$V-linux-riscv64" version
echo "BUILD-OK terraform $V"

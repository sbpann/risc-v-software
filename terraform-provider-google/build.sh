#!/bin/sh
# The two Google providers for Terraform, for linux/riscv64, from the official source tags,
# unmodified. HashiCorp publishes no riscv64 build of either. Output is laid out as a
# Terraform filesystem mirror: <mirror>/registry.terraform.io/hashicorp/<name>/<version>/linux_riscv64/
# One after the other, not together: each is a very large Go build.
set -eu
export PATH="$HOME/opt/go1.26.11/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0 GOFLAGS=-mod=readonly GOMAXPROCS=6
M="$HOME/build/tf-provider-google/mirror/registry.terraform.io/hashicorp"
for pv in google:8.11.0 google-beta:8.12.0; do
  p=${pv%%:*}; v=${pv##*:}
  cd "$HOME/build/tf-provider-google/$p"
  s=$(date +%s); go version; go mod verify
  mkdir -p "$M/$p/$v/linux_riscv64"
  go build -trimpath -ldflags "-s -w -X github.com/hashicorp/terraform-provider-$p/version.ProviderVersion=$v" \
    -o "$M/$p/$v/linux_riscv64/terraform-provider-${p}_v${v}_x5" .
  ls -l "$M/$p/$v/linux_riscv64/"
  echo "BUILD-OK $p $v in $(( $(date +%s)-s ))s"
done
echo ALL-DONE providers

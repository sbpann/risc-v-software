# Terraform 1.16.7 for linux/riscv64

Upstream: <https://github.com/hashicorp/terraform>. HashiCorp publishes no riscv64 build and no
riscv64 container image.

**No binary is attached here.** Terraform is under the Business Source License; this folder
holds the build recipe only. Build it yourself with [`build.sh`](build.sh).

- Source: the official tag `v1.16.7`, unmodified, `go mod verify` passed.
- Go 1.27.5 (official `linux-riscv64` toolchain; the tag's `go.mod` asks for 1.26.10), `CGO_ENABLED=0`.
- **`-X github.com/hashicorp/terraform/version.dev=no` is needed**, as in upstream's release
  builds. Without it the binary reports `1.16.7-dev`, and a configuration with an exact
  `required_version = "= 1.16.7"` refuses to run.
- Result: a static binary of about 104 MB that reports `Terraform v1.16.7 on linux_riscv64`.

Tested on a SpacemiT K3 with the two [Google providers](../terraform-provider-google/): `fmt`,
`init`, `validate`, and `terraform test` (106 tests of a real configuration, mocked provider)
pass, by hand and as a CI job. No `plan` or `apply` against a real cloud was run.

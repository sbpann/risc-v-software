# Terraform providers `google` 8.11.0 and `google-beta` 8.12.0 for linux/riscv64

Upstream: <https://github.com/hashicorp/terraform-provider-google> and
<https://github.com/hashicorp/terraform-provider-google-beta> (MPL-2.0). Neither is published
for riscv64 on the Terraform registry.

Binaries: release [`terraform-provider-google-riscv64`](../../../releases/tag/terraform-provider-google-riscv64).

- Source: the official tags `v8.11.0` and `v8.12.0`, unmodified, `go mod verify` passed.
- Go 1.26.11 (each `go.mod` asks for 1.26.0), `CGO_ENABLED=0`, and upstream's release flag
  `-X …/version.ProviderVersion=<version>`. See [`build.sh`](build.sh).
- Build time on a SpacemiT K3 with six cores: 406 s and 256 s. Each binary is about 120 MB.

## Using a self-built provider

1. Put the file where Terraform looks for local mirrors, for example
   `/usr/local/share/terraform/plugins/registry.terraform.io/hashicorp/google/8.11.0/linux_riscv64/terraform-provider-google_v8.11.0_x5`
   (unpack the released `.xz` and rename it to that name).
2. `terraform init` will refuse it against an existing `.terraform.lock.hcl`: "doesn't match any
   of the checksums previously recorded". Add the checksum once and commit the result:
   `terraform providers lock -platform=linux_riscv64 -fs-mirror=/usr/local/share/terraform/plugins`
3. `terraform init` then reports the provider as installed, "unauthenticated": it is not signed
   by HashiCorp. You are trusting this build.

Tested with Terraform 1.16.7 built the [same way](../terraform/): `init`, `validate` and
`terraform test` (106 tests, mocked provider). **No request to a real Google Cloud project was
made with these binaries.**

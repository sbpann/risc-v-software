Most of software in the newer releases do not include RISC-V support on their official release.
I built them from source for my own usage and I want to keep it for using in the future.
I think it is a good opportunity to share it with the others.

## What is here

Binaries are attached to this repository's [releases](../../releases). Each folder holds the
exact build script, any patches, and notes on what was and was not tested.

| Software | Version | Upstream RISC-V build? | Source changed? | Linking | Notes |
|---|---|---|---|---|---|
| [Forgejo](forgejo/) | 17.0.2 | none (amd64, arm64, arm-6 only) | no | static | with SQLite |
| [cloudflared](cloudflared/) | 2026.12.2 | none | no | static, pure Go | |
| [Forgejo runner](forgejo-runner/) | 13.3.0 | none | no | static, pure Go | runs a whole CI workflow, see [ci/](ci/) |
| [SQLite CLI](sqlite/) | 3.55.0 | none | no | dynamic (glibc) | |
| [Node.js](node/) | 26.15.1 | unofficial builds stop at 26.0.0 | **yes, 3 patches + 3 upstream V8 commits** | dynamic | release `r2`; 7,641 of 7,646 of Node's own tests pass |
| [Rolldown binding](rolldown/) | 1.5.1 | none | no | dynamic (Rust) | for Vite 8.4.4 / Vitest 5 |
| [lightningcss binding](lightningcss/) | 1.33.0 | none | no | dynamic (Rust) | for Vite 8 production builds |
| [Trivy](trivy/) | 0.77.0 | none | no | static, pure Go | `trivy config` tested |
| [Terraform providers google, google-beta](terraform-provider-google/) | 8.11.0, 8.12.0 | none | no | static, pure Go | tested with mocked `terraform test` only |
| [Terraform](terraform/) | 1.16.7 | none | no | static, pure Go | **recipe only, no binary** (licence) |

And a worked example of using them together: **[a whole CI workflow on riscv64](ci/)** (runner,
job images, Python wheels, a Firestore emulator, and building linux/amd64 images without an emulator).

## Read this before using a binary

- These are **unofficial** builds by one person, not by the upstream projects. No warranty.
  Prefer an official build whenever one exists for your platform.
- Verify what you download against `SHA256SUMS` in the release.
- Each project keeps its own licence. The source each binary was built from is linked, with
  its checksum, in the folder's README; for Forgejo and the Forgejo runner the source archive
  is also attached to the release.
- **Processor.** Everything was built on a SpacemiT K3 board, whose system compiler targets
  the RVA23 profile by default. The pure-Go binaries (cloudflared, Forgejo runner) use Go's
  default RISC-V baseline and should run on any 64-bit RISC-V Linux. Binaries with C code built
  by the system compiler (Forgejo's SQLite part, the SQLite CLI) are marked as using the bit
  manipulation and vector extensions and **may not run on older `rv64gc`-only boards**. Node.js
  and the two Rust bindings were compiled for `rv64gc` themselves but link the system's C
  runtime, which carries the same marking; treat them the same way. Only the K3 was tested.

## Build machine

| | |
|---|---|
| Board | SpacemiT K3 (8 × X100 + 8 × A100 cores; builds ran on the X100 cores), 32 GB memory |
| System | Bianbu 4.0.9 (based on Ubuntu 26.04), kernel 6.18, glibc 2.43 |
| C/C++ compiler | GCC 15.2 |
| Go | the official `linux-riscv64` toolchains from go.dev, the version each project's `go.mod` names |
| Date | December 2026 |

Every source archive and toolchain was checked against the checksum its publisher lists, where
one is published.

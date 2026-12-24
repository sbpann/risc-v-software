# A whole CI workflow on linux/riscv64, natively

This folder is the record of moving a real project's CI (Forgejo Actions: Go, Python, a
Vite/Vitest front end, Terraform, security scans, a Firestore emulator, Docker image builds)
from an x86 laptop to a SpacemiT K3 board, with no emulation. It is a worked example, not a
product: adapt the files.

**Result (2026-12-24):** every job of the workflow passes as a real job on the board, on a push
and on a pull request, with the workflow's gating jobs and its final "CI result" check.

| Job | Needed on riscv64 | Time on the K3 |
|---|---|---|
| Go service: vet, staticcheck, govulncheck, race tests, build | nothing; the official `golang` image has riscv64 | 53 s |
| Front end, two packages: lint, type check, Vitest, Vite 8.4.4 build | [Node image](images/node/), with the [Rolldown](../rolldown/) and [lightningcss](../lightningcss/) bindings | 33 s and 2 min 37 s |
| Python, two projects: ruff, mypy, pytest (2,489 and 475 tests) | [uv + Python image](images/uv-python/) and [eight wheels built locally](python-wheels/) | 7 min 7 s and 1 min 1 s |
| zizmor | built from its source archive into uv's cache ([script](python-wheels/warm-zizmor.sh)) | 5 s |
| Terraform: fmt, init, validate, test (106 tests) | [Terraform](../terraform/) and the [two Google providers](../terraform-provider-google/) built from source, in an [image](images/terraform/) | 1 min 21 s |
| Trivy config scan | [Trivy](../trivy/) built from source, in an [image](images/trivy/) | 13 s |
| Firestore emulator tests (71 tests) | an [emulator image](images/firestore-emulator/) | 9 min 5 s |
| Docker image builds for linux/amd64 | nothing but a Dockerfile written for cross-building; see below | 41 s and 127 s |

Times are single runs with warm caches, some with another job running beside them. The same
jobs on the x86 laptop take roughly a third to a half as long.

## The runner

[`runner/compose.yml`](runner/compose.yml) follows the usual hardened layout:

- **A dedicated Docker daemon** for jobs: the official `docker:dind` image (its published index
  includes riscv64), privileged, no host path, no published port. Docker-in-Docker works on
  the K3's 6.18 kernel.
- **The runner** is the [self-built static binary](../forgejo-runner/), mounted read-only into a
  bare Alpine container, since no riscv64 runner image is published. It reaches the daemon over
  an internal network with TLS and never touches the host's Docker socket.
- **Forgejo listens on the loopback address only**, so job containers reach it through a small
  systemd socket proxy ([`ci-forgejo-proxy.socket`](runner/ci-forgejo-proxy.socket)) on the
  Docker network's gateway address. The runner adds `--add-host=forgejo:<gateway>` to each job.
- The runner was registered from the server side with
  `forgejo forgejo-cli actions register --secret-file … --labels riscv64`. The secret file must
  be exactly 40 hexadecimal characters with no trailing newline.

## Findings worth knowing

**Official images with a riscv64 variant** (December 2026): `docker` (cli and dind), `golang`,
`python` (including 3.14 on Debian trixie), `alpine`, `debian`, `ubuntu`,
`gcr.io/distroless/static-debian13`. **Without one:** `node`, `ghcr.io/astral-sh/uv`,
`hashicorp/terraform`, `ghcr.io/aquasecurity/trivy`, Google's Cloud CLI emulator image, the
Forgejo runner.

**uv publishes riscv64 binaries** (`uv-riscv64gc-unknown-linux-gnu.tar.gz`, and a musl one), so
an image is just the official Python image plus that file.

**`uv sync --locked --no-build` does not reuse a source distribution that is already built in
the cache** (uv 0.13.7): it stops with "marked as `--no-build` but has no binary distribution".
What works is to keep `--no-build` and name the packages that may be built:
`UV_NO_BINARY_PACKAGE="pkg1 pkg2"`. With the cache filled beforehand, the install then takes
one to three seconds and compiles nothing. See [`python-wheels/`](python-wheels/).

**Terraform refuses self-built providers until the lock file knows them.** Put the providers in
`/usr/local/share/terraform/plugins/registry.terraform.io/<namespace>/<name>/<version>/linux_riscv64/`
(one of Terraform's implied local mirror directories; no CLI configuration needed), then run
`terraform providers lock -platform=linux_riscv64 -fs-mirror=/usr/local/share/terraform/plugins`
once and commit the added `h1:` lines.

**A Terraform build must set `version.dev=no`**, as upstream's release builds do. Without it the
binary calls itself `1.16.7-dev`, and an exact `required_version = "= 1.16.7"` refuses it.

**The Firestore emulator runs on riscv64.** The Cloud CLI is Python and the emulator is a Java
program. The image uses Debian's own Python and OpenJDK with the Cloud CLI's x86_64 archive,
whose bundled x86 Python is removed. The emulator in Cloud CLI 594.0.0 demands **Java 25 or
newer**; with Java 21 it exits at start. Its tests are slow here (9 minutes for 71 tests); the
reason was not looked into.

**The front end needs two native bindings** that their projects do not publish for riscv64.
Rolldown takes a path from `NAPI_RS_NATIVE_LIBRARY_PATH`; lightningcss wants its file inside
its own package folder as `lightningcss.linux-riscv64-gnu.node`. Both are tied to an exact
version of the package.

## Building linux/amd64 images on riscv64 without an emulator

Only `RUN` steps need the target processor. Pulling the target's base layers and copying files
into them works on any machine, so a Dockerfile can do its work on the build machine and still
produce an image for another processor. Build with `docker buildx build --platform linux/amd64`.

- **Go:** `FROM --platform=$BUILDPLATFORM golang:… AS builder`, `ARG TARGETOS TARGETARCH`, and
  `GOOS=$TARGETOS GOARCH=$TARGETARCH go build …` with `CGO_ENABLED=0`. The final stage only
  copies the binary into a distroless image. Two changed lines in an ordinary Dockerfile.
- **Python with uv:** run the builder stage on the build platform and let uv install the
  target's wheels without executing anything from them:
  `uv sync --locked --no-build --python-platform x86_64-manylinux_2_40`. The virtual
  environment's `bin/python` is a link to `/usr/local/bin/python3`, which is the same path in
  the target's Python image. The final stage must contain no `RUN`: use a numeric
  `USER 10001:10001` and `COPY --chown=10001:10001` instead of `groupadd`/`useradd`.

Both were tried on the K3. The Python image, loaded on an x86 machine, started Python and
imported its compiled packages (grpcio, cryptography, cffi, uvloop and others). The service
inside it was not started.

## Not done

- No performance tuning; the runner takes two jobs at a time.
- The images are loaded into the CI daemon by hand and are in no registry.
- The runner stack was not yet seen coming back after a restart of the board.

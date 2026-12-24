# Forgejo runner 13.3.0 for linux/riscv64

Upstream: <https://code.forgejo.org/forgejo/runner>. Licence: GPL-3.0-or-later.

Upstream publishes binaries and container images for amd64 and arm64 only.

## Source

Unmodified official tag `v13.3.0`:

    https://code.forgejo.org/forgejo/runner/archive/v13.3.0.tar.gz
    sha256 d3ffdb586c8ea16cf2c18e68cdee9cf66dbc31a2a08e651987ab64df17b48170

(The checksum of the archive as downloaded.) No `vendor/` folder: dependencies came through
the Go module proxy with the checksum database on, and `go mod verify` passed.

## Build

Go 1.26.11 (its `go.mod` toolchain line), no C compiler. See [`build.sh`](build.sh):

    export GOTOOLCHAIN=local CGO_ENABLED=0
    go mod verify
    go build -trimpath -tags "netgo osusergo" \
      -ldflags "-s -w -X code.forgejo.org/forgejo/runner/v13/internal/pkg/ver.version=v13.3.0" \
      -o forgejo-runner-13.3.0-linux-riscv64 .

A few minutes on the K3. No patches.

## Result

`forgejo-runner-13.3.0-linux-riscv64`: statically linked pure Go, about 20 MB (5.7 MB as `.xz`).

    $ ./forgejo-runner-13.3.0-linux-riscv64 --version
    forgejo-runner version v13.3.0

## Tested

**It runs real jobs.** Registered with Forgejo 17.0.2 under its own label, with a dedicated
`docker:dind` daemon, it ran a whole CI workflow of 13 jobs (Go, Python, a Node front end,
Terraform, scans, a service container, Docker builds) on a push and on a pull request, two jobs
at a time. The setup is in [`../ci/`](../ci/). Not tested: the host and LXC back ends, the
cache server, and long uptimes.

Keep in mind that a runner on riscv64 also needs riscv64 job images, and many common ones
(Node, the uv Python image, Terraform, Trivy) have none yet.

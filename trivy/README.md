# Trivy 0.77.0 for linux/riscv64

Upstream: <https://github.com/aquasecurity/trivy> (Apache-2.0). Releases and the container
image cover amd64, arm64, ppc64le and s390x, not riscv64.

Binary: release [`trivy-0.77.0`](../../../releases/tag/trivy-0.77.0).

- Source: the official tag `v0.77.0`, unmodified, `go mod verify` passed.
- Go 1.27.5 (the tag's `go.mod` asks for 1.27.0), `CGO_ENABLED=0`, version set with
  `-X github.com/aquasecurity/trivy/pkg/version/app.ver=0.77.0`. See [`build.sh`](build.sh).
- Result: a static binary of about 157 MB that reports `Version: 0.77.0`.

Tested on a SpacemiT K3: `trivy config` over a Terraform folder and two Dockerfiles, with
`--skip-check-update --skip-version-check`, as a CI job (13 s). Image scanning, the
vulnerability database and every other mode were not tried.

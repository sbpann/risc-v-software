# cloudflared 2026.12.2 for linux/riscv64

Upstream: <https://github.com/cloudflare/cloudflared>. Licence: Apache-2.0.

Cloudflare publishes Linux builds for 386, amd64, arm, armhf and arm64 and a container image
for amd64 and arm64, none for riscv64.

## Source

Unmodified official tag `2026.12.2`:

    https://github.com/cloudflare/cloudflared/archive/refs/tags/2026.12.2.tar.gz
    sha256 e3d378cd68010c3f911b9ca33b3b3ea434de21ad5b0863ed5ceecaa311247a4a

(This is the checksum of the archive as downloaded; GitHub publishes none for tag archives.)
The repository has no `vendor/` folder, so dependencies came through the Go module proxy with
the checksum database on (Go's defaults), and `go mod verify` passed.

## Build

Go 1.27.5 (what its `go.mod` asks for), no C compiler. See [`build.sh`](build.sh):

    export GOTOOLCHAIN=local CGO_ENABLED=0
    go mod verify
    go build -trimpath -ldflags "-X main.Version=2026.12.2 -X main.BuildType=self-built-riscv64" \
      -o cloudflared-2026.12.2-linux-riscv64 ./cmd/cloudflared

75 seconds on the K3. No patches were needed, which suggests adding `linux/riscv64` to the
upstream release matrix is a build-configuration change. Not checked for that purpose:
upstream's own Makefile and release scripts.

## Result

`cloudflared-2026.12.2-linux-riscv64`: statically linked pure Go, about 37 MB (16 MB as `.xz`).

    $ ./cloudflared-2026.12.2-linux-riscv64 --version
    cloudflared version 2026.12.2 (built unknown with self-built-riscv64)

## Tested

Running a remotely managed tunnel (`tunnel --no-autoupdate run --token-file …`) with HTTP and
SSH routes: it registers its four connections and serves traffic, including across a reboot.

Not run: cloudflared's test suite. Other modes (quick tunnels, WARP routing, `access`) were not tried.

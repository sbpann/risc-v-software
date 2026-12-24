#!/bin/sh
# Builds zizmor (a Rust program, no riscv64 wheel on PyPI) from its source archive into CI's
# uv cache, so the zizmor job can run it with UV_NO_BINARY_PACKAGE=zizmor and --no-build.
# usage: warm-zizmor.sh <version>
set -eu
docker exec ci-docker docker run --rm -v ci-uv-cache:/ci-uv-cache -e UV_CACHE_DIR=/ci-uv-cache \
  -e UV_LINK_MODE=copy -e UV_PYTHON_DOWNLOADS=never -e CARGO_BUILD_JOBS=8 -e ZV="$1" \
  ci-uv-riscv64:0.13.7-python3.14-trixie sh -euc '
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain stable >/dev/null 2>&1
    . "$HOME/.cargo/env"; rustc --version; cd /tmp
    uvx "zizmor==$ZV" --version
    echo "=== check, as the job does it (plus the allow-by-name variable)"
    UV_NO_BINARY_PACKAGE=zizmor uvx --no-build "zizmor==$ZV" --version && echo ZIZMOR-OK
  '

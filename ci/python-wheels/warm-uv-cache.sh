#!/bin/sh
# Fills CI's uv cache (volume ci-uv-cache inside ci-docker) with wheels built from the locked
# source archives of the packages that publish no riscv64 wheel.
# "uv sync --locked --no-build" alone does NOT use them (uv 0.13.7 refuses a package that has
# no wheel, built in the cache or not). The jobs must also allow those packages by name:
#   UV_NO_BINARY_PACKAGE="cbor2 cffi cryptography google-crc32c grpcio pyyaml uvloop"
# (or --no-binary-package per package). With the cache filled that installs in seconds and
# compiles nothing; with it empty the job would try to compile and fail for lack of Rust.
# usage: warm-uv-cache.sh <source.tgz>   (an archive holding pyproject.toml and uv.lock of the root
#        project and of a second one in the folder "subproject"; adapt the two loops to your layout.
#        The import line at the end lists the packages this was written for.)
# google-crc32c is built in its pure-Python form (CRC32C_PURE_PYTHON=1): Debian trixie has no
# libcrc32c package for it to link to.
# Run again whenever uv.lock moves one of those packages, or the cache volume is dropped.
set -eu
docker exec -i ci-docker docker run --rm -i \
  -v ci-uv-cache:/ci-uv-cache -e UV_CACHE_DIR=/ci-uv-cache -e UV_LINK_MODE=copy -e UV_PYTHON_DOWNLOADS=never \
  -e GRPC_PYTHON_BUILD_EXT_COMPILER_JOBS=8 -e MAKEFLAGS=-j8 -e CARGO_BUILD_JOBS=8 -e CRC32C_PURE_PYTHON=1 \
  ci-uv-riscv64:0.13.7-python3.14-trixie sh -euc '
    mkdir /work && cd /work && tar -xzf -
    apt-get update -qq && apt-get install -y -qq --no-install-recommends pkg-config cmake >/dev/null
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain stable >/dev/null 2>&1
    . "$HOME/.cargo/env"; rustc --version
    for d in . subproject; do
      # The projects set "no-build = true"; only in this throw-away copy, lift it for the build.
      echo "=== build allowed: $d"; ( cd "$d" && cp pyproject.toml /tmp/pp.bak && sed -i "/^no-build = true$/d" pyproject.toml && uv sync --locked 2>&1 | tail -25; cp /tmp/pp.bak pyproject.toml )
    done
    for d in . subproject; do
      echo "=== check, as the jobs do it: $d"; ( cd "$d" && rm -rf .venv && UV_NO_BINARY_PACKAGE=\"cbor2 cffi cryptography google-crc32c grpcio pyyaml uvloop\" uv sync --locked --no-build > /tmp/nb.txt 2>&1 && { tail -3 /tmp/nb.txt; echo "NO-BUILD-OK $d"; } || { tail -6 /tmp/nb.txt; echo "NO-BUILD-FAILED $d"; } )
    done
    cd subproject && uv run --locked --no-build python -c "import cbor2, cffi, cryptography, google_crc32c, grpc, yaml, uvloop; print(\"IMPORT-OK\", google_crc32c.implementation, grpc.__version__, cryptography.__version__)"
    echo WARM-DONE
  ' < "$1"

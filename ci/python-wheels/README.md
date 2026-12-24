# Python packages with no riscv64 wheel

For a project locked with uv on CPython 3.14, these had no riscv64 wheel on PyPI in December
2026 and built cleanly from their source archives on a SpacemiT K3 (Debian trixie container,
GCC 14, Rust 1.100.1):

| Package | Version | Needs to build | Note |
|---|---|---|---|
| cbor2 | 6.3.0 | Rust | |
| cffi | 2.1.1 | libffi headers | |
| cryptography | 50.0.2 | Rust, OpenSSL headers | |
| google-crc32c | 1.9.0 | | built in its pure-Python form (`CRC32C_PURE_PYTHON=1`); it warns at import |
| grpcio | 1.85.1 | a C++ compiler, time | about 40 minutes on eight cores |
| pyyaml | 6.0.3 and 6.0.5 | libyaml headers | built with the C extension |
| uvloop | 0.23.0 | autoconf, automake, libtool | |
| zizmor | 1.33.1 | Rust | a command-line tool, run with `uvx` |

The official `python:3.14-trixie` image already carries the C toolchain and the headers; the
scripts add `pkg-config`, `cmake` and Rust (rustup) in a throw-away container.

No wheel files are published here. The scripts build into uv's cache:

- [`warm-uv-cache.sh`](warm-uv-cache.sh): `uv sync --locked` with building allowed, for the
  projects in an archive, then the check the CI jobs make. As published it is adapted from the
  one that was run (folder names made generic) and was not run again in this form.
- [`warm-zizmor.sh`](warm-zizmor.sh): the same for zizmor.

**A job then needs `UV_NO_BINARY_PACKAGE="cbor2 cffi …"` beside `--no-build`.** `--no-build`
alone refuses a package without a wheel even when it is already built in the cache (uv
0.13.7). The cache must be filled again whenever the lock file moves one of these packages.

RISE's index (<https://pypi.riseproject.dev/simple>, see
<https://riseproject.dev/2026/11/23/python-on-risc-v-1500-packages-and-counting/>) carried
riscv64 wheels for five of these at the same versions when checked on 2026-12-24 (cffi,
google-crc32c, grpcio, pyyaml 6.0.3, uvloop), and not cbor2 6.3.0, pyyaml 6.0.5 or zizmor
1.33.1. It was not used here, because the project's lock file pins PyPI's files.

Tested with these builds: a real project's test suites, 2,489 and 475 tests, pass.

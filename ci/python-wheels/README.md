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

## protobuf: installs without an error, but slow

protobuf 7.36.2 has no riscv64 wheel on PyPI either, but it does not fail like the packages
above. PyPI also carries a `py3-none-any` wheel, so uv installs that one: the pure-Python
version, without the compiled `upb` backend that x86_64 and aarch64 get. Nothing warns about it.
To see which one is in use:

    python -c "from google.protobuf.internal import api_implementation as a; print(a.Type())"

`upb` is the compiled one, `python` the slow one.

**The source archive builds unpatched** on the K3 in about 80 seconds, in the same uv + Python
image (Debian trixie, GCC 14.2, Python 3.14.11), and gives `upb`:

    UV_NO_BINARY_PACKAGE=protobuf uv sync --locked

    https://files.pythonhosted.org/packages/d9/89/5b8517baa72f84a67b8a307ba953c91057af618bf40bf676f3c03551f8f0/protobuf-7.36.2.tar.gz
    sha256 497d0463ff3316681da6c0b9e8d06cb465d61abce00b613ab42226175644d1bb   (as listed on PyPI)

Measured on the K3's X100 cores on 2026-12-25 with [`protobuf-bench.py`](protobuf-bench.py):
90,000 messages of 466 bytes, each decoded into a Python dict, and one written per 300 read.

| Backend | Runs | Time | Per message |
|---|---|---|---|
| `upb` (built from source) | 3 | 8.8 to 9.1 s | about 0.1 ms |
| `python` (what PyPI's wheel gives) | 2 | 174.5 and 177.3 s | about 1.95 ms |

**About 20 times faster**, with the same decoded data from both. The runs shared the board with
each other (three at a time at most) and with its usual services, but not with a CI job. The
`python` runs used the built package with `PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION=python`.

This is a synthetic test of protobuf alone: a real program gains less, by however much of its
time goes elsewhere. protobuf's own test suite was not run.

RISE's index had a riscv64 wheel for protobuf 7.36.2 on 2026-12-25. It was not tried here.

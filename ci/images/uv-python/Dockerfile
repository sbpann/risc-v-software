# CI image for the Python jobs on linux/riscv64: the riscv64 stand-in for
# ghcr.io/astral-sh/uv:0.13.7-python3.14-trixie, which is not published for riscv64.
# Same base family (Debian trixie, official Python 3.14 image) plus uv's own riscv64 binary.
FROM python:3.14-trixie@sha256:1a2244eb9c1f40330594e20bc12c862ec8c3aba4ad6f8d027305f24e5330f561
ADD --checksum=sha256:48aff38af87c7c8255beb9b51b3676598045786ac5197de15fea54ebfe6c72e1 \
    https://github.com/astral-sh/uv/releases/download/0.13.7/uv-riscv64gc-unknown-linux-gnu.tar.gz /tmp/uv.tgz
RUN tar -xzf /tmp/uv.tgz -C /usr/local/bin --strip-components=1 && rm /tmp/uv.tgz \
 && uv --version && python --version

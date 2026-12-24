# CI image for the Node jobs on linux/riscv64. There is no official Node image for riscv64.
# Base: Ubuntu 26.04, the same C library (glibc 2.43) the Node build below was linked against.
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd

# What the workflow steps use besides Node: git over HTTPS, and a CA bundle.
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates git \
 && rm -rf /var/lib/apt/lists/*

# Node 26.15.1 built natively with the upstream V8 fixes: release node-26.15.1-r2 of
# github.com/sbpann/risc-v-software. The checksum is the one published with that release.
COPY node-v26.15.1-upstreamfix-linux-riscv64.tar.xz /tmp/node.tar.xz
RUN echo "a69bdd6f5bb0ff757f7da63e6d9376d27edc71bc592e42f1956b6b58b7dfce71  /tmp/node.tar.xz" | sha256sum -c - \
 && apt-get update && apt-get install -y --no-install-recommends xz-utils \
 && tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 \
 && rm /tmp/node.tar.xz \
 # The archive carries a globally installed pnpm; the workflow installs the pinned one itself.
 && rm -rf /usr/local/lib/node_modules/pnpm /usr/local/bin/pnpm /usr/local/bin/pnpx /usr/local/bin/pn /usr/local/bin/pnx \
 && apt-get purge -y xz-utils && rm -rf /var/lib/apt/lists/* \
 && node --version && npm --version

# Native bindings that their projects do not publish for riscv64 (same repository, releases
# rolldown-binding-1.5.1 and lightningcss-binding-1.33.0). Nothing loads them by default:
# a job points Rolldown at its file with NAPI_RS_NATIVE_LIBRARY_PATH and copies the
# lightningcss file into node_modules/lightningcss/.
COPY rolldown-binding.linux-riscv64-gnu.1.5.1.node lightningcss.linux-riscv64-gnu.1.33.0.node bindings.sha256 /opt/riscv64-bindings/
RUN cd /opt/riscv64-bindings && sha256sum -c bindings.sha256

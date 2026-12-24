# Firestore emulator for the CI service container on linux/riscv64: the stand-in for
# gcr.io/google.com/cloudsdktool/google-cloud-cli:594.0.0-emulators, which has no riscv64 version.
# The Cloud CLI is Python and the emulator is a Java program, so both run on Debian's own
# Python and OpenJDK. The paths the workflow's service command uses are kept:
#   /google-cloud-sdk/platform/bundledpythonunix/bin/python3   and   gcloud on PATH.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
ARG SDK=594.0.0
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates curl python3 openjdk-25-jre-headless \
 && rm -rf /var/lib/apt/lists/*
# The x86_64 archive is used for its Python sources only; its bundled x86 Python is removed.
RUN curl -fsSL -o /tmp/sdk.tgz https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-${SDK}-linux-x86_64.tar.gz \
 && tar -xzf /tmp/sdk.tgz -C / && rm /tmp/sdk.tgz \
 && rm -rf /google-cloud-sdk/platform/bundledpythonunix \
 && mkdir -p /google-cloud-sdk/platform/bundledpythonunix/bin \
 && ln -s /usr/bin/python3 /google-cloud-sdk/platform/bundledpythonunix/bin/python3
ENV PATH=/google-cloud-sdk/bin:$PATH CLOUDSDK_PYTHON=/usr/bin/python3 CLOUDSDK_CORE_DISABLE_PROMPTS=1 CLOUDSDK_COMPONENT_MANAGER_DISABLE_UPDATE_CHECK=1
RUN gcloud --version && gcloud components install beta cloud-firestore-emulator --quiet 2>&1 | tail -5 \
 && ls /google-cloud-sdk/platform/cloud-firestore-emulator/ && java -version 2>&1 | head -1

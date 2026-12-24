# trivy 0.77.0 for the CI job on linux/riscv64: the stand-in for the vendor image, which has no riscv64
# version. The binary is built on the board from the official source tag (~/build/trivy/build.sh).
FROM alpine:3.22@sha256:83dbecfdac58e324392811b60f0810be7f05f8ba16c8ab27fbd2fc71b7c3f680
RUN apk add --no-cache git ca-certificates
COPY trivy /usr/local/bin/trivy
RUN echo "779fcc0642efd29a5ea52585406f0d9a4285bde19fa934e0f87610829447e764  /usr/local/bin/trivy" | sha256sum -c - && trivy --version | head -n 1

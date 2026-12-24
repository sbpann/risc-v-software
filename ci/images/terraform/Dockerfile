# terraform 1.16.7 for the CI job on linux/riscv64: the stand-in for the vendor image, which has no riscv64
# version. The binary is built on the board from the official source tag (~/build/terraform/build.sh).
FROM alpine:3.22@sha256:83dbecfdac58e324392811b60f0810be7f05f8ba16c8ab27fbd2fc71b7c3f680
RUN apk add --no-cache git ca-certificates
COPY terraform /usr/local/bin/terraform
RUN echo "21a69012de509281e5cee6547aa7e024e2e4e52c2cce6934dff372b6d8b6deda  /usr/local/bin/terraform" | sha256sum -c - && terraform --version | head -n 1
# The two Google providers, built on the board from the official source tags
# (~/build/tf-provider-google/build.sh). HashiCorp publishes neither for riscv64. This path is
# one of Terraform's implied local mirror directories, so "terraform init" takes these two
# providers from here and nothing else changes. The repository's .terraform.lock.hcl must list
# their checksums for linux_riscv64 (terraform providers lock -platform=linux_riscv64).
COPY plugins/ /usr/local/share/terraform/plugins/

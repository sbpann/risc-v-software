# Forgejo 17.0.2 for linux/riscv64

Upstream: <https://forgejo.org>, source at <https://codeberg.org/forgejo/forgejo>.
Licence: GPL-3.0-or-later.

Forgejo publishes binaries and container images for amd64, arm64 and arm-6, not for riscv64.

## Source

Unmodified official source archive:

    https://codeberg.org/forgejo/forgejo/releases/download/v17.0.2/forgejo-src-17.0.2.tar.gz
    sha256 5b08f6c24819aeb62b80f2f50f989cfcdfde0a8887f66438cbf32b556b1b6efb

The archive already contains the built web interface and all Go dependencies (`vendor/`), so
the build needs no Node.js and downloads nothing.

## Build

Go 1.26.11 (the `toolchain` line of Forgejo's `go.mod`, and what the official 17.0.2 was built
with), GCC and `make`. See [`build.sh`](build.sh); the essential part:

    export GOFLAGS=-mod=vendor GOTOOLCHAIN=local
    export TAGS="bindata timetzdata sqlite sqlite_unlock_notify netgo osusergo"
    export LDFLAGS="-linkmode external -extldflags -static"
    make backend        # result: ./gitea

About 20 minutes on the K3. The slow part at the end is SQLite's C code and the link.

The linker warns that `dlopen` in a static binary needs the shared libraries at run time. That
concerns SQLite's loadable extensions, which Forgejo does not use.

## Result

`forgejo-17.0.2-linux-riscv64`: statically linked, about 112 MB (35 MB as `.xz`).

    $ ./forgejo-17.0.2-linux-riscv64 --version
    forgejo version 17.0.2 (release name 17.0.2) built with GNU Make 4.4.1, go1.26.11 : bindata, timetzdata, sqlite, sqlite_unlock_notify, netgo, osusergo

It reports `17.0.2`; the official build reports `17.0.2+gitea-1.22.0`. It opened data written by
the official 17.0.2 without complaint.

## Tested

- Fresh SQLite database: `forgejo migrate`, start, health endpoint, home page, creating a user.
- A real instance's dump (made by the official amd64 17.0.2 with `forgejo dump`) restored and
  served: `forgejo doctor check` passes, repositories pass `git fsck`, the API and git over
  HTTPS work.

Not run: Forgejo's own test suite. Databases other than SQLite were not tried.

## Restoring a dump made by `forgejo dump`

Two things cost time:

- `forgejo-db.sql` writes strings as `unistr('…')`, which SQLite has only from version 3.50.
  An older `sqlite3` fails on every such row. (That is why the [SQLite CLI](../sqlite/) is here.)
- Load it with foreign keys off and in one transaction; otherwise it fails on table order, or
  takes minutes instead of seconds:

      ( echo "PRAGMA foreign_keys=OFF; BEGIN;"; cat forgejo-db.sql; echo "COMMIT;" ) | sqlite3 gitea.db

When moving an instance to new paths, also run `forgejo admin regenerate hooks`: the git hook
scripts carry the paths of the binary and of `app.ini`.

## Processor note

The Go part uses Go's default RISC-V baseline. The C part (SQLite, and the statically linked
C library) was compiled by the board's system compiler, which targets RVA23 by default, so the
binary is marked as using the B and V extensions. It may not run on `rv64gc`-only boards.

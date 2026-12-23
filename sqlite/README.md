# SQLite 3.55.0 command-line shell for linux/riscv64

Upstream: <https://sqlite.org>. SQLite is in the public domain.

Built because the distribution's `sqlite3` (3.46) is too old to load a Forgejo dump:
`forgejo dump` writes strings as `unistr('…')`, a function SQLite has from 3.50.

## Source

Unmodified official archive:

    https://sqlite.org/2026/sqlite-autoconf-3550000.tar.gz
    sha3-256 21ba795069fe2197759d1622c281c299e1953c6640c327bc5604e2b0a8367a27   (as listed on sqlite.org's download page)
    sha256   1d9c4569215c99f8e8e1c4a8aa405a89105de45bb1ce010a6bfba9dfa74049e8

## Build

GCC 15.2 and `make`. See [`build.sh`](build.sh):

    ./configure --prefix=$HOME/opt/sqlite-3.55.0 --disable-shared && make -j8 && make install

## Result

`sqlite3-3.55.0-linux-riscv64`: the shell only, with SQLite compiled in. **Dynamically linked**
against the system's `libc`, `libm` and `libz`, built on glibc 2.43, so it needs a system at
least that new (Ubuntu 26.04 or similar).

**Processor:** compiled with the board compiler's default target (RVA23, including the B and V
extensions). It may not run on `rv64gc`-only boards.

## Tested

`select unistr('caf\u00e9');` and loading a 95 MB Forgejo SQL dump (129 tables) with a clean
`pragma integrity_check` and no foreign-key violations; the result matched a reference load
made with another SQLite of the same generation.

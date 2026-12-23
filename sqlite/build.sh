#!/bin/sh
# Builds the SQLite command-line shell natively on this RISC-V machine from the official
# "autoconf" source archive, into $HOME/opt/sqlite-3.55.0.
set -eu
cd "$HOME/build/sqlite/src"
./configure --prefix="$HOME/opt/sqlite-3.55.0" --disable-shared
make -j8
make install
"$HOME/opt/sqlite-3.55.0/bin/sqlite3" --version
echo BUILD-OK

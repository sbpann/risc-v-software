# Node.js 26.15.1 for linux/riscv64 (work in progress)

Upstream: <https://nodejs.org>, source at <https://github.com/nodejs/node>.

**Status: no binary is published here yet.** The patched build described below was still
compiling when this page was written. Whether the result runs `node`, `npm` and `pnpm` is not
yet known. This page records the build failure and the patches, because they are useful on
their own.

Node has no official riscv64 build. The unofficial builds
(<https://unofficial-builds.nodejs.org>) include exactly one 26.x release for riscv64,
v26.0.0, out of 24. On the SpacemiT K3 that v26.0.0 build prints its version, but its `npm`
dies with "Illegal instruction"; the cause was not investigated.

## Source

Official archive, with three patches (below):

    https://nodejs.org/dist/v26.15.1/node-v26.15.1.tar.xz

checked against the release's `SHASUMS256.txt` (its GPG signature was not checked).
Bundled V8 14.6.202.34-node.59, bundled Highway 1.3.0.

## Unpatched, it does not build on riscv64 with GCC

There are two separate problems: two compile errors with one cause (Highway), and one link
error with another (a template that is never instantiated explicitly).

### Problem 1: two compile errors in V8's use of Highway

`./configure && make -j8` with GCC 15.2 stops in V8, first here:

    ../deps/v8/src/json/json-stringifier.cc:3404:33: error: no matching function for call to
      'Set(hwy::N_SCALAR::FixedTag<unsigned char, 16>&, int)'
    ../deps/v8/src/json/json-stringifier.cc:3409:33: error: no matching function for call to
      'LoadU(hwy::N_SCALAR::FixedTag<unsigned char, 16>&, const unsigned char*&)'

and, once that is patched, a second time here:

    ../deps/v8/third_party/highway/src/hwy/ops/shared-inl.h:369:27: error: static assertion failed: Too many lanes
    ../deps/v8/src/strings/string-hasher.cc:82:38: error: no matching function for call to
      'Set(hwy::N_SCALAR::FixedTag<short unsigned int, 8>&, uint16_t)'

#### Cause

1. Node's `common.gypi` compiles riscv64 with `-march=rv64gc`: no vector extension.
2. With no vector instructions available, Highway selects its scalar target
   (`hwy::N_SCALAR`), in which a vector has exactly one lane.
3. Two V8 functions ask for a vector with a fixed number of lanes and have no fallback for
   that target.

Four V8 files use Highway. The two that ask for a fixed lane count fail; the two that ask for
a scalable vector compile unchanged:

| V8 file | Function | Asks Highway for | Unpatched, `-march=rv64gc` |
|---|---|---|---|
| `src/json/json-stringifier.cc` | `FastJsonStringifier<Char>::AppendStringSIMD` | `hw::FixedTag<SrcChar, 16>` | **fails** |
| `src/strings/string-hasher.cc` | `detail::IsOnly8BitSIMD` | `hw::FixedTag<uint16_t, 8>` | **fails** |
| `src/runtime/runtime-regexp.cc` | (line 2180) | `hw::ScalableTag<SChar>` | compiles |
| `src/strings/unicode.cc` | (line 33) | `hw::ScalableTag<int8_t>` | compiles |

No other file under `deps/v8/src` uses `FixedTag`. So this is not "Highway on riscv64" in
general: it is `FixedTag<T, N>` with N greater than 1 used without a fallback for Highway's
scalar target. x64 and arm64 never select that target, because their baselines always include
SSE2 or NEON; riscv64 with `rv64gc` does.

This is probably why the unofficial riscv64 builds stop at v26.0.0, but that was not verified.
Also not verified: which V8 change introduced the two functions, and whether V8's or Node's
main branch already fixes this. **Check both before reporting it upstream.**

### Problem 2: a link error in V8's RISC-V code generator

After all of V8 has compiled, linking V8's snapshot tool fails:

    ld: .../deps/v8/src/maglev/riscv/maglev-ir-riscv.o: in function
      `v8::internal::maglev::Float64Min::GenerateCode(...)':
    maglev-ir-riscv.cc: undefined reference to `void v8::internal::MacroAssembler::
      FloatMinMaxHelper<double>(FPURegister, FPURegister, FPURegister, MaxMinKind)'
    (and the same for Float64Max::GenerateCode)
    collect2: error: ld returned 1 exit status
    make[1]: *** [tools/v8_gypfiles/mksnapshot.target.mk:272: .../out/Release/mksnapshot] Error 1

#### Cause

`MacroAssembler::FloatMinMaxHelper<F_TYPE>` is a member template that is declared in
`src/codegen/riscv/macro-assembler-riscv.h` but defined in `macro-assembler-riscv.cc`. That
file uses it four times (`Float32Max`, `Float32Min`, `Float64Max`, `Float64Min`), and
`src/maglev/riscv/maglev-ir-riscv.cc` calls `FloatMinMaxHelper<double>` directly. Nothing
instantiates the template explicitly, so the second file relies on the first one happening to
emit an out-of-line copy. GCC 15.2 inlined all four uses and emitted none: `nm` on
`macro-assembler-riscv.o` shows no `FloatMinMaxHelper` symbol at all. Presumably clang, which
upstream builds V8 with, emits one; that was not checked.

This is independent of Problem 1: it would affect a GCC build of V8 for riscv64 whether or
not vectors are enabled, and it only shows at link time, after hours of compiling.

## The patches

In [`patches/`](patches/), made against v26.15.1; apply from the top of the Node source tree
with `patch -p0`:

- `0001-v8-json-stringifier-scalar-highway.patch`: when `HWY_TARGET == HWY_SCALAR`,
  `AppendStringSIMD` returns `AppendStringSWAR(chars, length, 0, 0, no_gc)`, the 8-bytes-at-a-time
  integer path V8 already uses for strings under 32 characters and for tails.
- `0002-v8-string-hasher-scalar-highway.patch`: when `HWY_TARGET == HWY_SCALAR`,
  `IsOnly8BitSIMD` skips its vector loop; its own character loop below then covers the string.

- `0003-v8-riscv-floatminmaxhelper-instantiation.patch`: two explicit instantiation
  definitions of `MacroAssembler::FloatMinMaxHelper`, for `float` and `double`, in
  `macro-assembler-riscv.cc` right after the template's definition. Other correct fixes would
  be to move the definition into the header, or to have maglev call the existing non-template
  wrappers `Float64Min` / `Float64Max`. **Not yet confirmed: the build had not reached that
  link again when this page was last updated.**

Both files of patches 0001 and 0002 compile with the patches. Cost of those two: with `-march=rv64gc` there are no vector
instructions in the binary anyway, so nothing real is lost against what that configuration
could deliver. What is not gained is the speed of a vector-enabled build for these two
operations (`JSON.stringify` of long strings, and one string check).

Other ways to fix Problem 1, not tried:

1. V8: use Highway's capped or scalable tags instead of fixed lane counts, so the same code
   works on the scalar target and with RVV.
2. Node: build riscv64 with the vector extension (`-march=rv64gcv`) or with Highway's runtime
   dispatch. This changes which processors the binary runs on, and makes the compiler free to
   use vector instructions everywhere in Node and V8. Whether the unpatched files compile that
   way has not been tested yet; it would confirm the diagnosis.

## Build

GCC 15.2, Python 3.14, `make` (no `ninja`). See [`build.sh`](build.sh):

    ./configure --prefix=$HOME/opt/node-v26.15.1 && make -j8 && make install

On the K3 with eight cores this is a matter of hours: V8 alone is well over a thousand large
C++ files. After a failure, running `make` again continues from where it stopped.

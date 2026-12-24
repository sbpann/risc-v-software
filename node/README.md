# Node.js 26.15.1 for linux/riscv64

Upstream: <https://nodejs.org>, source at <https://github.com/nodejs/node>.

**Status (2026-12-24): two builds are published. The recommended one,
[`node-26.15.1-r2`](../../../releases/tag/node-26.15.1-r2), uses patches 0001 to 0003 plus the
three upstream V8 fixes, keeps the vector extension on, and passed 7,641 of 7,646 of Node's own
tests on the K3 (see "Tested"). The first build,
[`node-26.15.1-r1`](../../../releases/tag/node-26.15.1-r1) (patches 0001 to 0004, vector code
off), stays as a pre-release.**

Node has no official riscv64 build. The unofficial builds
(<https://unofficial-builds.nodejs.org>) include exactly one 26.x release for riscv64,
v26.0.0, out of 24. On the SpacemiT K3 (vector length 256 bits) that v26.0.0 build prints its
version, but its `npm` dies with "Illegal instruction"; so did the first build made here.

**Credit, and a correction to an earlier version of this page.** The run-time crash is a known
V8 bug that V8's RISC-V maintainers fixed in March 2026; Node 26.15.1 still ships a V8
without the fix. Arch Linux RISC-V's `nodejs` package
(<https://github.com/felixonmars/archriscv-packages/tree/master/nodejs>) backports those fixes,
and reading it is what showed this. No new bug report is needed for the crash. What may still
be unreported is that **Node 26 does not build with GCC on riscv64** (Problems 1 and 2
below). Arch's package sets `CC=/usr/bin/clang` and `CXX=/usr/bin/clang++`, so it would not
meet them if they are specific to GCC; that clang avoids them was not tested here. See
"What Arch's package does" below for what was and was not taken from it.

## What Arch's package does, and what this build took from it

Read from its `riscv64.patch` on 2026-12-24 (the package may have changed since).

| In Arch's package | Used here? |
|---|---|
| V8 commits `634bfd45341b`, `cac8aa44a153` (RVV lmul) and `def38dd3f872` (Wasm lazy-compile jumps) | yes, the same three commits, taken from V8's repository |
| `CC`/`CXX` set to clang. Its comment links <https://github.com/riscv-forks/electron/issues/7>, a WebAssembly error with Node 23; it does not mention the GCC build failures described on this page | no: GCC 15.2 |
| `hwy-broken-rvv.diff`: defines `HWY_BROKEN_TARGETS=HWY_RVV` for riscv64 in `tools/v8_gypfiles/highway.gyp` | no. It touches the same area as patches 0001 and 0002; whether it alone lets GCC build was not tested |
| `v8-debug-source-position.patch` (a change in V8's `src/codegen/compiler.cc`) | no |
| `wasm-simd-skip.patch`, WPT workers cut from 10 to 2 (test suite only) | no |
| removes `test/parallel/test-snapshot-reproducible.js` (<https://github.com/nodejs/node/issues/63914>) and `test/wasi/test-wasi-pthread.js` (<https://github.com/nodejs/node/issues/59146>) | no; the first one fails here too, see "Tested" |
| tests run as `make test-only JOBS=2 TEST_CI_ARGS=--timeout=480` | same timeout, `JOBS=4` |

Patches 0001 to 0004 on this page are not from Arch.

| # | Shows up as | Where | Cause | Handled here by | Upstream |
|---|---|---|---|---|---|
| 1a | compile error (GCC) | V8 `json-stringifier.cc` | Highway `FixedTag<T,16>` on its scalar target | patch 0001 | not checked |
| 1b | compile error (GCC) | V8 `string-hasher.cc` | Highway `FixedTag<uint16_t,8>` on its scalar target | patch 0002 | not checked |
| 2 | link error (GCC) | V8 `macro-assembler-riscv.cc` | template never instantiated explicitly | patch 0003 | not checked |
| 3 | "Illegal instruction" at run time, VLEN ≠ 128 | V8's RISC-V 128-bit SIMD code generator | sets `e64, mf2`, which the processor rejects | patch 0004 (blunt), or the two upstream commits | **fixed in V8**: `634bfd45`, `cac8aa44` |
| 4 | "Illegal instruction" with a large WebAssembly module | V8's Wasm lazy-compile jump slots | jump offset silently truncated (probable match, not proven here) | upstream commit | **fixed in V8**: `def38dd3` |

## Source

Official archive, with the patches below:

    https://nodejs.org/dist/v26.15.1/node-v26.15.1.tar.xz

checked against the release's `SHASUMS256.txt` (its GPG signature was not checked).
Bundled V8 14.6.202.34-node.59, bundled Highway 1.3.0.

## Unpatched, it does not build on riscv64 with GCC

There are two separate build problems: two compile errors with one cause (Highway), and one
link error with another (a template that is never instantiated explicitly).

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
2. With no vector instructions available, Highway uses a fallback target. Its normal fallback
   is `HWY_EMU128` (128-bit vectors emulated with scalar code), in which this code compiles.
   But Highway marks that target broken for every GCC older than 16
   (`HWY_BROKEN_EMU128` in `hwy/detect_targets.h`, citing GCC bug 106322 and a later issue) and
   then selects `HWY_SCALAR` (`hwy::N_SCALAR`), in which a vector has exactly one lane. **So
   this is specific to GCC** older than 16. Arch builds with clang; that the code compiles with
   clang was not tested here.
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
  wrappers `Float64Min` / `Float64Max`.

With the three patches the whole tree compiles and links. Cost of 0001 and 0002: with `-march=rv64gc` there are no vector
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

## Problem 3: "Illegal instruction" at run time, in V8's regexp compiler

With the three patches, `node --version` and simple scripts work, but `npm --version` dies:

    $ node deps/npm/bin/npm-cli.js --version
    Illegal instruction

Switching V8's parts off one at a time:

| Flags | `npm --version` |
|---|---|
| (none) | Illegal instruction |
| `--no-opt`, `--no-maglev`, `--no-sparkplug`, `--no-turbofan`, all together, `--liftoff-only` | Illegal instruction |
| `--jitless` | works |
| `--regexp-interpret-all` | works |
| **`--no-regexp-simd`** | **works** |

A hot JavaScript loop, a small WebAssembly module, a simple regular expression and Node's
built-in modules all run; some regular expression that npm uses triggers it.

### The exact instruction

[`tools/sigill.c`](tools/sigill.c) is a small `LD_PRELOAD` helper that prints the faulting
address and the bytes there. With `node --regexp-simd`:

    SIGILL pc=0x3f7782458c code=1 bytes=57 ec 09 42

The generated code around it (decoded by hand; this binutils printed the vector instructions
as `.insn`):

    c5f17057    vsetivli zero, 2, e64, mf2, ta, mu
    00000997    auipc    s3, 0
    57c9b983    ld       s3, 1404(s3)
    4209ec57    vmv.s.x  v24, s3          <- SIGILL

`vsetivli` asks for 64-bit elements (SEW=64) with a fractional group multiplier (LMUL=1/2).
The vector specification only requires a fractional LMUL to support SEW up to LMUL × ELEN, which
for ELEN=64 and LMUL=1/2 is 32. This processor (VLEN=256, ELEN=64) rejects the combination: it
sets `vill`, and the next vector instruction traps. [`tools/vtype.c`](tools/vtype.c) asks the
processor directly:

    VLEN = 256 bits
    e64,mf2 (what V8 sets)   vtype=0x8000000000000000 vill=1 vl=0
    e64,m1                   vtype=0x0000000000000058 vill=0 vl=2
    e32,mf2                  vtype=0x0000000000000057 vill=0 vl=4

V8 reports `supports_wasm_simd_128=1, vlen=256` on this board. The likely reasoning in V8: to
get exactly 128 bits out of 256-bit registers it halves LMUL, which is valid for elements up to
32 bits and not for 64-bit ones. That reading of V8's intent was not checked against its source;
the trap and the `vill` result above were measured.

### It is not only the regexp compiler

Building with `--v8-options="--no-regexp-simd"` as the default (the flag is refused in
`NODE_OPTIONS`, and a wrapper script does not survive tools that start `node` from
`process.execPath`) made `npm` and `pnpm` work. But Vitest then died at the very same
instruction, `vmv.s.x` after `vsetivli zero, 2, e64, mf2`, in generated code that has nothing
to do with regular expressions. The faulty sequence comes from V8's shared 128-bit SIMD code
generator for RISC-V, and no single flag switches all of its users off.

### Two ways to handle it

**The proper fix, already upstream in V8** (found through Arch's package, see the top):

- `634bfd45341b` "[riscv] Fix vector lmul calculation for RVV" (2026-03-16)
- `cac8aa44a153` "[riscv] Fix lmul calculation in SetSimd128Half for VLEN 256/512" (2026-03-18)

Both change `src/codegen/riscv/assembler-riscv.h` and apply to the V8 in Node 26.15.1 (the
second on top of the first). [`build-with-upstream-fixes.sh`](build-with-upstream-fixes.sh)
builds that way, together with `def38dd3f872` "[riscv] Replace JAL with AUIPC/JALR in lazy
compile jump slots" (2026-08-27). Because they change a header that much of V8 includes, it
is a rebuild of hours (about four here). **Result: it builds, and it passes everything the
blunt workaround passed and Node's own test suite; see "Tested". This is the build to use.**

**The blunt workaround used first, `0004-v8-riscv-rvv-only-when-vlen-128.patch`:** V8 only
enables the vector extension when the vector length is exactly 128 bits. On this board it then
generates no vector code at all. It changes one `.cc` file, so it rebuilds in minutes, and it
is confirmed to work (see "Tested"). Its cost: WebAssembly modules that require SIMD are
rejected, and nothing is vectorised.

## Tested: the build with the upstream fixes (r2)

On the K3, with patches 0001 to 0003, the three upstream V8 commits, no patch 0004 and no
`--no-regexp-simd` (so V8 generates vector code, regular expressions included):

| | Result |
|---|---|
| build with GCC 15.2, `make -j8` | pass |
| `npm --version`, `npm install -g pnpm` (both died with "Illegal instruction" before the fixes) | pass |
| a real project's front-end jobs: install, lint, type check, Vitest (45 files, 1,282 tests in two packages), two Vite 8.4.4 builds, with the Rolldown and lightningcss bindings from this repository | pass |
| Node's own suite, `make test-only JOBS=4 TEST_CI_ARGS=--timeout=480` | 7,641 pass, 5 fail, in 24 minutes |

The five failures:

- `parallel/test-http2-invalid-last-stream-id`, `parallel/test-http2-premature-close`,
  `parallel/test-net-socket-connect-without-cb`, `parallel/test-tcp-wrap-listen`: all four
  stop with `getaddrinfo ENOTFOUND localhost`. Cause found afterwards: the board's `/etc/hosts`
  has `::1 ip6-localhost ip6-loopback` but no `::1 localhost`, and on this build
  `dns.lookup('localhost', {family: 6})` gives `ENOTFOUND`. So these are the board's
  configuration, not Node. They were not rerun with the entry added.
- `parallel/test-snapshot-reproducible`: two start-up snapshots built one after the other
  were not byte-identical. This is a known Node issue, not specific to RISC-V:
  <https://github.com/nodejs/node/issues/63914> ("fails when ASLR is enabled"); Arch's
  package removes the test for that reason.

So none of the five points at this build.

## Tested: the first build (r1)

On the K3, with patches 0001 to 0004 and the build option `--v8-options="--no-regexp-simd"`
(which patch 0004 makes redundant):

| | Result |
|---|---|
| `node --version`, JSON, arithmetic, a hot loop, a small WebAssembly module, built-in modules | pass |
| `npm --version` (11.21.3), `npm install -g pnpm@12.27.0` | pass |
| a project with pnpm 12: `pnpm install --frozen-lockfile`, ESLint, TypeScript, a plain Node build script | pass |
| Vitest 5 on a small package (3 files, 36 tests), with the self-built [Rolldown](../rolldown/) binding | pass |
| Vitest 5 on a React app (41 files, 1,236 tests), with the self-built Rolldown and [lightningcss](../lightningcss/) bindings | pass |
| Vite 8 production build of that app (two builds) | pass |

Vite 8 and Vitest 5 need two native add-ons that publish nothing for riscv64, Rolldown and
lightningcss; see their folders. Rolldown's WebAssembly fallback did not work as a substitute:
Node died with "Illegal instruction" at an address holding zero bytes, which fits Problem 4 in
the table at the top (a large Wasm module and a truncated jump), though that was not proven.

Not run on this build: Node's own test suite (`make test`); `cctest` was built and not run. This build
has no `Temporal` support (`configure` disables it when no Rust toolchain is on the path).

## Build

GCC 15.2, Python 3.14, `make` (no `ninja`). Apply the patches, then see
[`build.sh`](build.sh) (the first, blunt variant):

    ./configure --prefix=$HOME/opt/node-v26.15.1 --v8-options="--no-regexp-simd"
    make -j8 && make install

On the K3 with eight cores a clean build takes about three and a half hours: V8 alone is
around 1,700 large C++ files. After a failure, running `make` again continues from where it
stopped. Changing a `configure` option recompiles Node's own sources (about 200 files), not V8.

The result is dynamically linked against the system's `libc`, `libm`, `libstdc++` and
`libgcc_s` (glibc 2.43, GCC 15), so it needs a system at least that new, and a container image
for it has to be based on one (Ubuntu 26.04, not Debian 13).

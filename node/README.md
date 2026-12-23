# Node.js 26.15.1 for linux/riscv64

Upstream: <https://nodejs.org>, source at <https://github.com/nodejs/node>.

**Status: it builds and runs, with three source patches and one build option. No binary is
published here yet**, because not everything that was tried with it passes (see "Tested").

Node has no official riscv64 build. The unofficial builds
(<https://unofficial-builds.nodejs.org>) include exactly one 26.x release for riscv64,
v26.0.0, out of 24. On the SpacemiT K3 that v26.0.0 build prints its version, but its `npm`
dies with "Illegal instruction". The build made here did exactly the same until the cause was
found (Problem 3 below), so that crash is not about how the binary was built.

In short, four things stand between the v26.15.1 source and a working Node on this board:

| # | Shows up as | Where | Cause | Handled here by |
|---|---|---|---|---|
| 1a | compile error | V8 `json-stringifier.cc` | Highway `FixedTag<T,16>` on the scalar target | patch 0001 |
| 1b | compile error | V8 `string-hasher.cc` | Highway `FixedTag<uint16_t,8>` on the scalar target | patch 0002 |
| 2 | link error | V8 `macro-assembler-riscv.cc` | template never instantiated explicitly (GCC) | patch 0003 |
| 3 | "Illegal instruction" at run time | V8's regexp compiler with SIMD | sets a vector configuration (`e64, mf2`) the processor does not support | build option `--v8-options=--no-regexp-simd` |

## Source

Official archive, with the three patches below:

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

### Handled here by a build option, not a patch

`node` refuses `--no-regexp-simd` in `NODE_OPTIONS`, and a wrapper script does not survive
tools that start further `node` processes from `process.execPath`. So the default is built in:

    ./configure --prefix=... --v8-options="--no-regexp-simd"

V8's code is unchanged; the feature is only off by default. `node --regexp-simd` turns it back
on and reproduces the crash, which is convenient for a bug report.

A proper upstream fix would be in V8's RISC-V code generator: use `m1` for 64-bit elements, or
not enable the 128-bit SIMD paths in this form when VLEN is not 128. Not attempted here.

## Tested

Everything below is with the build option above, on the K3.

| | Result |
|---|---|
| `node --version`, JSON, arithmetic, a hot loop, a small WebAssembly module, built-in modules | pass |
| `npm --version` (11.21.3), `npm install -g pnpm@12.27.0` | pass |
| a real project with pnpm 12: `pnpm install --frozen-lockfile`, ESLint, TypeScript type check, a plain Node build script | pass |
| the same project's Vitest 5 tests and Vite 8 build | **fail** |

The failures are not in Node's build as such:

1. Vite 8 and Vitest 5 use the Rolldown bundler, which ships a prebuilt native binding per
   platform and has none for riscv64 (`@rolldown/binding-linux-riscv64-gnu` exists on npm only
   as a 0.0.0 placeholder): "Cannot find native binding".
2. Rolldown's fallback is its WebAssembly build, `@rolldown/binding-wasm32-wasi`. pnpm skips it
   on riscv64 unless told otherwise (`supportedArchitectures: { cpu: [current, wasm32] }`).
3. With that fallback installed, Node dies with "Illegal instruction" again. This time the
   faulting address holds zero bytes, so it is not the instruction of Problem 3, and none of
   the WebAssembly compiler flags tried (`--liftoff-only`, `--no-liftoff`, `--no-wasm-tier-up`,
   `--wasm-lazy-compilation`, `--no-wasm-opt`) changes it. **Cause not yet found.**

Not run: Node's own test suite (`make test`); `cctest` was built and not run.

## Build

GCC 15.2, Python 3.14, `make` (no `ninja`). Apply the three patches, then see
[`build.sh`](build.sh):

    ./configure --prefix=$HOME/opt/node-v26.15.1 --v8-options="--no-regexp-simd"
    make -j8 && make install

On the K3 with eight cores a clean build takes about three and a half hours: V8 alone is
around 1,700 large C++ files. After a failure, running `make` again continues from where it
stopped. Changing a `configure` option recompiles Node's own sources (about 200 files), not V8.

The result is dynamically linked against the system's `libc`, `libm`, `libstdc++` and
`libgcc_s` (glibc 2.43, GCC 15), so it needs a system at least that new, and a container image
for it has to be based on one (Ubuntu 26.04, not Debian 13).

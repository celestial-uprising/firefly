# Project Firefly — Unified Compiler & Linker Flags Specification

Target: x86_64 AMD Zen 3 (znver3) on Fedora 44
Compiler Suite: AOCC 6.0 (aoc, aoc++, ld.lld, llvm-ar, llvm-ranlib, llvm-nm, llvm-strip)
GPU Targets: NVIDIA Pascal (60-real / sm_60) and Ampere (86-real / sm_86)

---

## 1. Project-Wide Optimization Flags & Linking Policy

- **Static-First Linking Policy:** For every language, the default build goal is static linking of all non-GCC dependencies so binaries carry zero extra third-party runtime dependencies. Dynamic linking against the GCC/glibc runtime (`libc.so.6`, `libm.so.6`, `libgcc_s.so.1`, `libstdc++.so.6` where applicable) is always allowed because GCC runtime libraries are guaranteed on the target bootc OS. Any exception allowing dynamic linking against a non-GCC shared library (such as when a dependency is already required by other components of the greater bootc OS project) requires explicit project-owner approval.
- -O3: High-level optimization including loop unrolling, inlining, and aggressive vectorization.
- -march=znver3: Emits Zen 3 ISA instructions (AVX2, FMA, SHA, VAES, VPCLMULQDQ, etc.).
- -mtune=znver3: Tunes scheduling, alignment, and cache behavior for Zen 3 microarchitecture.
- -fPIC: Generates position-independent code required for PIE executables, shared libraries, and cgo/ld.lld links.
- -flto=full: Whole-program link-time optimization across C/C++ translation units with ld.lld.
- -zopt: Enables AOCC/LLVM compiler/code-layout optimization (compiler flag; never pass -z,opt to ld.lld).
- -fscalar-transform: Applies AOCC scalar transformations to simplify scalar expressions and control flow.
- -floop-transform: Enables AOCC loop restructuring passes (fusion, interchange, tiling, unrolling).
- -faggressive-loop-transform: Applies deeper loop transformations for compute-heavy workloads.
- -fremap-arrays: Reorganizes array layouts/accesses to improve cache locality and TLB behavior.
- -fstruct-layout=7: Enables AOCC structure layout optimization/reordering/splitting.
- -fveclib=AMDLIBM: Routes vectorized math calls to AMD's tuned AMDLIBM library.
- -fuse-ld=lld: Selects LLVM's ld.lld linker.
- -l:libamdlibm.a: Links the static AMDLIBM archive during final linking.

Layer discipline: Keep -flto=full, -fveclib=AMDLIBM, -l:libamdlibm.a, and aggressive AOCC loop/struct flags scoped to userspace builds where validated—never leak them into Linux kernel KCFLAGS or KBUILD_LDFLAGS.

---

## 2. Language Profiles

### C & C++ (AOCC 6.0 + ld.lld + Static Non-GCC Dependencies)

export CC="aoc"
export CXX="aoc++"
export LD="ld.lld"
export AR="llvm-ar"
export RANLIB="llvm-ranlib"
export NM="llvm-nm"
export STRIP="llvm-strip"

export CFLAGS="-O3 -march=znver3 -mtune=znver3 -fPIC -flto=full -zopt -fscalar-transform -floop-transform -faggressive-loop-transform -fremap-arrays -fstruct-layout=7 -fveclib=AMDLIBM"
export CXXFLAGS="${CFLAGS}"
export LDFLAGS="-fuse-ld=lld -flto=full -O3 -static-libstdc++ -static-libgcc -Wl,-O3,--gc-sections,--as-needed,--no-fatal-warnings -l:libamdlibm.a"

Build non-GCC third-party libraries statically (`.a` archives) and bind them via `-Wl,-Bstatic -l:<lib>.a -Wl,-Bdynamic` (and Meson `--default-library=static` / `--prefer-static` or CMake `-DBUILD_SHARED_LIBS=OFF`), keeping dynamic linking strictly for the GCC/glibc runtime and explicitly approved bootc OS shared libraries. For compatibility-sensitive C/C++ targets (such as strict POSIX utilities or OpenZFS userland), use the safer profile (-fno-unwind-tables -fno-asynchronous-unwind-tables as needed and omit risky transforms if a target requires them).

### Linux Kernel (7.2.15 — C & Rust)

make LLVM=1 \
  KCFLAGS="-O3 -march=znver3 -mtune=znver3" \
  KBUILD_LDFLAGS="-fuse-ld=lld" \
  -j"$(nproc)"

Keep userspace LTO, fast-math, and AMDLIBM flags out of kernel builds. For CONFIG_RUST=y, match the rustup toolchain version reported by scripts/min-tool-version.sh rustc with rust-src installed and let Kbuild manage KRUSTFLAGS.

### Rust (Userspace Binaries & Crates)

export CC="aoc"
export CXX="aoc++"
export AR="llvm-ar"
export CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER="aoc"
export RUSTFLAGS="-C target-cpu=znver3 -C link-arg=-fuse-ld=lld -C link-arg=-l:libamdlibm.a"

cargo build --release --locked

Vendor/statically compile crate C/C++ dependencies (e.g., `libgit2`, `openssl`, `sqlite` via static/vendored features or static `.a` archives) so the resulting binary requires no non-GCC shared libraries at runtime unless an explicit bootc OS exception is granted.

### CUDA (nvcc + AOCC Host + CMake)

cmake -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=aoc \
  -DCMAKE_CXX_COMPILER=aoc++ \
  -DCMAKE_CUDA_ARCHITECTURES="60-real;86-real" \
  -DCMAKE_CUDA_FLAGS="-O3 --use_fast_math" \
  -DCMAKE_CXX_FLAGS="-O3 -march=znver3 -mtune=znver3 -fPIC -flto=full -zopt -fveclib=AMDLIBM" \
  -DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=lld -O3 -static-libstdc++ -static-libgcc -l:libamdlibm.a" \
  -DGGML_CUDA=ON \
  -DGGML_CUDA_F16=ON \
  -DGGML_CUDA_GRAPHS=ON

### Go (Static / CGO + AOCC + ld.lld)

Prefer `CGO_ENABLED=0` for pure-Go binaries so they emit self-contained executables with zero external shared library dependencies. When CGO is required (or for approved dynamic bootc OS exceptions), avoid nested single quotes inside EXTRA_LDFLAGS / -ldflags when passing -extldflags; repeat -extldflags per flag instead, and never pass -z,opt to ld.lld:

export GOOS="linux"
export GOARCH="amd64"
export GOAMD64="v3"
export GOFLAGS="-buildmode=pie"
export CGO_ENABLED="1"
export CGO_CPPFLAGS="-fPIC"
export CGO_CFLAGS="-O3 -march=znver3 -mtune=znver3 -fPIC -zopt"
export CC="aoc"
export CXX="aoc++"

go build -trimpath \
  -ldflags="-s -w -extldflags=-fuse-ld=lld -extldflags=-static-libstdc++ -extldflags=-static-libgcc -extldflags=-Wl,-O3,--gc-sections,--as-needed,--no-fatal-warnings" \
  ./...

### Python Native Extensions, Bun/TypeScript & Lua / LuaJIT Modules

For standalone TypeScript/JS CLI tools built with Bun, compile single-file self-contained ELF binaries (`bun build --compile`) so no JS runtime is required on the target. For Python native extensions and Lua/LuaJIT C modules:

export CC="aoc"
export CXX="aoc++"
export LDSHARED="aoc++ -shared -fuse-ld=lld"
export CFLAGS="-O3 -march=znver3 -mtune=znver3 -fPIC -flto=full -zopt -fveclib=AMDLIBM"
export CXXFLAGS="${CFLAGS}"
export LDFLAGS="-fuse-ld=lld -flto=full -O3 -static-libstdc++ -static-libgcc -l:libamdlibm.a"

### Assembly (x86_64 / Zen 3)

aoc -c -O3 -march=znver3 -mtune=znver3 -fPIC kernel_zen3.S -o kernel_zen3.o
ld.lld -O3 -zopt kernel_zen3.o -o kernel_zen3

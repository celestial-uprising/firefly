# Project Firefly — Field Notes, Roadblocks & Diagnostic Playbook

---

## 1. Known Roadblocks & Fixes

- Roadblock 1 — cp: cannot overwrite non-directory '/./usr/sbin' with directory: On Fedora 44, /bin, /sbin, /lib, /lib64, and /usr/sbin are usrmerge symlinks. Normalize staging directories in a Fedora stage before merging.
- Roadblock 2 — --prefix=/out dumping files at root: Always use --prefix=/usr with DESTDIR=/out so files land under /out/usr/....
- Roadblock 3 — RUN failing inside FROM scratch: FROM scratch has no shell or coreutils. Run all moves, stripping, and checks in a Fedora stage and use FROM scratch only for COPY --from=....
- Roadblock 4 — bootc container lint var-tmpfiles warnings: Clean /var/cache/*, /var/log/*, /var/tmp/*, /run/*, /tmp/*, and /var/lib/dkms in EORUN_CLEANUP without deleting /var/lib/* wholesale.
- Roadblock 5 — dive high wasted bytes from staging cleanup: Normalize and stage firefly:* artifacts in stage-prep / firefly-stage rather than copying and deleting inside the final image.
- Roadblock 6 — LLVM OpenMP out-of-tree CMake errors: Configure from ${LLVM_SRC}/runtimes with -DLLVM_ENABLE_RUNTIMES=openmp, -DLLVM_INCLUDE_TESTS=OFF, -DOPENMP_INCLUDE_TESTS=OFF, -DLIBOMP_BUILD_UNITTESTS=OFF, and -DOPENMP_ENABLE_LIBARCHER=OFF.
- Roadblock 7 — Unwanted runtime shared library dependencies on minimal bootc: Default to full static linking for non-GCC dependencies across all languages (building static `.a` dependencies from source where needed), while allowing dynamic linking against the GCC/glibc runtime (always available on target) and only permitting dynamic linking for select shared system dependencies explicitly approved for the broader bootc OS image.
- Roadblock 8 — Go -ldflags quoting error ("flag provided but not defined: -O3"): Do not nest single quotes inside EXTRA_LDFLAGS / -ldflags; pass repeated -extldflags flags instead.
- Roadblock 9 — file: command not found in post-install ELF checks: Do not assume file is installed; inspect ELF magic bytes or invoke readelf directly.
- Roadblock 10 — ld.lld relocation errors (R_X86_64_32 / R_X86_64_64) against PIE / cgo / Go targets: Ensure -fPIC is present in C/C++ and cgo flags when linking PIE or shared objects, and pass GOFLAGS="-buildmode=pie" with CGO_CPPFLAGS="-fPIC" when Go links against external/cgo objects with ld.lld.
- Roadblock 11 — C-only targets warning on unused -static-libstdc++: Pure C links (including cgo C dependencies) with aoc can emit -Wunused-command-line-argument for -static-libstdc++; this is harmless with --no-fatal-warnings.
- Roadblock 12 — Meson fallback subprojects missing codegen modules (e.g., venus-protocol requiring mako): Include python3-mako (and cmake if checked prior to subproject fallback) in Fedora 44 build dependencies.
- Roadblock 13 — ld.lld: warning: unknown -z value: opt in Go builds: -zopt is a compiler driver flag (e.g., CGO_CFLAGS), not an ELF -z linker option. Never pass -Wl,-z,opt or -extldflags=-Wl,-z,opt to ld.lld.

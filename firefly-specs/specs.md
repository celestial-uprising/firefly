# Project Firefly — Build & Linking Policy Specification (SPECS_2.md)

Target Architecture: Fedora 44 (`fc44.x86_64`), AMD Zen 3 (`znver3`)
Toolchain: AOCC 6.0 (`aoc` / `aoc++`), `ld.lld`, `-flto=full`, `-zopt`

---

## Dynamic Linking & Exemption Policy

- **Default Policy:** Static-first linking for all non-GCC dependencies.
- **Allowed Dynamic Runtime Libraries:**
  - GCC/glibc runtime (`libc`, `libm`, `libgcc_s`, `libstdc++`) always available on target.
  - Explicitly approved shared OS runtime dependencies across Project Firefly.
  - Target-exempted runtime libraries installed directly on the target environment (`playerctl`, `libmpdclient`).
- **Disallowed Dynamic Dependencies (Unless Exempted on Target):**
  - `libsigc++` / `libsigc++20` (`libsigc++-2.0`), `glibmm2.4`, `atkmm`, `cairomm`, `pangomm`, `gtkmm3.0`, `spdlog`, `gpsd-libs`, and unused media/audio backends (`libpulse`, `libsndio`, `libmpdclient` when not installed on target).
- **Post-Link Gate:** Audit final ELF binaries with `readelf -d` to reject any non-exempted forbidden `NEEDED` entries.
# Project Firefly — Immutable bootc OS Image Specification (bella.cf)

OS Base: Fedora 44 bootc
RootFS: Btrfs + composefs
Goal: Zero-warning bootc container lint, static-first userland binaries (dynamic linking allowed only for GCC/glibc, explicitly approved shared OS dependencies, and target-exempted libraries such as playerctl and libmpdclient), and clean layer efficiency (dive)

---

## 1. Multi-Stage Assembly Pipeline

1. Base RootFS Stage (fedora-bootc:44): Prepares the Fedora 44 bootc base rootfs and core runtime packages—specifically the GCC/glibc runtime (always available on target), shared runtime libraries explicitly approved for dynamic linking across the greater bootc OS project (e.g., GTK3/GTK4/layer-shell, PipeWire/WirePlumber, systemd/udev, jsoncpp, fmt), and target-installed exempted runtime libraries (`playerctl`, `libmpdclient`)—while excluding unapproved non-exempted libraries (`libsigc++`, `libsigc++20`, `glibmm2.4`, `atkmm`, `cairomm`, `pangomm`, `gtkmm3.0`, `spdlog`, `gpsd-libs`), which must be statically linked or disabled.
2. Staging & Normalization Stage (stage-prep from fedora:44): Copies firefly:* artifact payloads and runs symlink/usrmerge normalization (/bin, /sbin, /lib, /lib64, /usr/sbin, /share, /systemd) before assembling the final image.
3. Clean Payload Stage (firefly-stage from scratch): Holds the normalized single-layer payload without intermediate build churn.
4. Final bootc Image Stage (from scratch): Combines the base rootfs, COPY --from=firefly-stage / /, kernel 7.2.15 + depmod + dracut initramfs (btrfs + ostree + vfio), EORUN_CLEANUP, bootc container lint, and OCI bootc labels.

Never run shell commands inside a FROM scratch stage; perform all filesystem operations in a Fedora-based stage prior to FROM scratch.
# Project Firefly — Kernel, OpenZFS & GPU/Compute Stack Specification

Kernel Target: Linux 7.2.15 (C + Rust for Linux with CONFIG_RUST=y)
Filesystems: Built-in Btrfs (CONFIG_BTRFS_FS=y, CONFIG_BTRFS_FS_POSIX_ACL=y) and built-in OpenZFS (CONFIG_ZFS=y via ./configure LLVM=1 --enable-linux-builtin and ./copy-builtin)
GPU & Compute Stack: CUDA (60-real;86-real), AOCC 6.0, ZenDNN, OpenMP, mimalloc

---

## 1. Kernel Build & Export Rules

- Isolate kernel flags to KCFLAGS="-O3 -march=znver3 -mtune=znver3" and KBUILD_LDFLAGS="-fuse-ld=lld" with LLVM=1.
- Never pass userspace -flto=full, -ffast-math, -zopt, -fveclib=AMDLIBM, or -l:libamdlibm.a into kernel builds.
- For Rust kernel modules, install the rustup toolchain matching scripts/min-tool-version.sh rustc along with rust-src, bindgen-cli, clang-devel, and dwarves.
- Export /boot (vmlinuz, System.map, config) and /lib/modules/7.2.15-... (merged into /usr/lib/modules/ in bootc).

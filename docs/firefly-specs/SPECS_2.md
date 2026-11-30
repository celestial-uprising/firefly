# Project Firefly — Build & Linking Policy Specification (SPECS_2.md)

Target Architecture: Fedora 44 (`fc44.x86_64`), AMD Zen 3 (`znver3`)
Toolchain: AOCC 6.0 (`aoc` / `aoc++`), `ld.lld`, `AMDLIBM` (`-fveclib=AMDLIBM`, `-l:libamdlibm.a`), `-flto=full`, `-zopt`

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

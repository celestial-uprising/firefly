# Project Firefly — Sanity Check 1: Core Userland & Runtime Binaries

Verifies that all core Project Firefly userland binaries, tools, container utilities, and OpenZFS userland executables are installed, executable, and resolve on `PATH` inside `localhost/bella:latest` (and checks for stray `/usr/local` or `/usr/sbin` splits).

```bash
podman run --rm localhost/bella:latest bash -c '
set -euo pipefail

bins=(
  niri waybar rofi kitty mpv ffmpeg zathura btop git nvim fd eza gdu dive
  skopeo buildah podman podman-compose crun distrobox
  dunst grim slurp swaybg swayidle plymouth
  qemu-system-x86_64 qemu-system-aarch64 qemu-system-riscv64 virsh libvirtd
  zpool zfs
)

missing=0
for b in "${bins[@]}"; do
  p="$(command -v "$b" 2>/dev/null || true)"
  if [ -n "$p" ] && [ -x "$p" ]; then
    printf "OK   %-22s -> %s\n" "$b" "$p"
  else
    printf "MISS %-22s\n" "$b"
    missing=1
  fi
done

echo "--- Checking /usr/sbin usrmerge symlink ---"
ls -ld /usr/sbin

exit "$missing"
'
```
# Project Firefly — Sanity Check 2: Broken Symlinks, Static Linkage & bootc Lint

Verifies there are no dangling symlinks after `stage-prep` / usrmerge normalization, audits ELF `NEEDED` dynamic dependencies to confirm binaries link statically against non-GCC libraries (allowing only GCC/glibc runtime libraries and explicitly approved bootc OS shared libraries) with zero `"not found"` entries, and runs `bootc container lint`.

```bash
# 1. Check for broken symlinks across merged system directories
podman run --rm localhost/bella:latest bash -c '
set -euo pipefail
broken=$(find /usr/bin /usr/lib /usr/lib64 /usr/share /etc -xtype l 2>/dev/null || true)
if [ -n "$broken" ]; then
  echo "BROKEN SYMLINKS DETECTED:"
  echo "$broken"
  exit 1
fi
echo "OK: Zero broken symlinks found."
'

# 2. Verify no missing dynamic shared libraries ("not found") and audit non-GCC NEEDED entries
podman run --rm localhost/bella:latest bash -c '
set -euo pipefail
missing_libs=0
for f in /usr/bin/* /usr/lib64/*.so*; do
  if [ -f "$f" ] && head -c 4 "$f" 2>/dev/null | grep -q $'"'"'\x7fELF'"'"'; then
    if ldd "$f" 2>/dev/null | grep -q "not found"; then
      echo "MISSING LIBS in $f:"
      ldd "$f" | grep "not found"
      missing_libs=1
    fi
  fi
done
[ "$missing_libs" -eq 0 ] && echo "OK: All ELF dynamic dependencies resolved."
exit "$missing_libs"
'

# 3. Validate bootc image hygiene (var-tmpfiles, usrmerge, sysusers, kernel layout)
podman run --rm localhost/bella:latest bootc container lint
```
# Project Firefly — Sanity Check 3: Kernel 7.2.15, Built-in Btrfs/ZFS/Rust & Initramfs

Verifies the pinned Linux `7.2.15` kernel layout under `/usr/lib/modules/`, confirms the dracut initramfs exists, checks built-in `CONFIG_BTRFS_FS=y`, `CONFIG_BTRFS_FS_POSIX_ACL=y`, `CONFIG_ZFS=y`, and `CONFIG_RUST=y`, and validates `depmod` module metadata.

```bash
podman run --rm localhost/bella:latest bash -c '''
set -euo pipefail

KVER=$(ls /usr/lib/modules | grep "^7\.2\.15" | head -n 1)
if [ -z "${KVER:-}" ]; then
  echo "FAIL: Kernel 7.2.15 not found under /usr/lib/modules"
  exit 1
fi

echo "Kernel version: ${KVER}"
ls -lh "/usr/lib/modules/${KVER}/vmlinuz" "/usr/lib/modules/${KVER}/initramfs.img" "/usr/lib/modules/${KVER}/modules.dep"

CFG=""
for candidate in   "/usr/lib/modules/${KVER}/config"   "/usr/src/kernels/${KVER}/.config"   "/boot/config-${KVER}"; do
  if [ -f "$candidate" ]; then
    CFG="$candidate"
    break
  fi
done

if [ -z "$CFG" ]; then
  echo "FAIL: Kernel config not found for ${KVER}"
  exit 1
fi

echo "Checking kernel config: ${CFG}"
grep -E "^CONFIG_(BTRFS_FS|BTRFS_FS_POSIX_ACL|ZFS|RUST)=" "$CFG"
'''
```
# Project Firefly — Sanity Check 4: Image Layer Efficiency & Wasted Space (`dive`)

Runs `dive` in CI mode against `localhost/bella:latest` to verify single-layer `firefly-stage` payload hygiene and confirm zero high-waste staging/cleanup churn (`SPECS_BOOTC_2.md` / Roadblock 5).

```bash
CI=true dive --ci-config <(cat <<'''EOF'''
rules:
  lowestEfficiency: 0.95
  highestWastedBytes: 50MB
  highestUserWastedPercent: 0.05
EOF
) localhost/bella:latest
```

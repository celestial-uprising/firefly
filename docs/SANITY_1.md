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

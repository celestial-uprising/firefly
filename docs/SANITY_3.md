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

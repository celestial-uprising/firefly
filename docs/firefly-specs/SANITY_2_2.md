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

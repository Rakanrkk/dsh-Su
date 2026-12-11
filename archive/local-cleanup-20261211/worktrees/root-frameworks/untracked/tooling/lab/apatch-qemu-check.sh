#!/usr/bin/env bash
set -euo pipefail
found=0
for pid in $(pgrep -f qemu-system-aarch64 2>/dev/null); do
  exe=$(readlink "/proc/$pid/exe" 2>/dev/null || true)
  case "$exe" in
    */qemu-system-aarch64)
      echo "qemu pid=$pid exe=$exe"
      found=1
      ;;
  esac
done
if [ "$found" -eq 0 ]; then
  echo "no qemu-system-aarch64 running"
fi

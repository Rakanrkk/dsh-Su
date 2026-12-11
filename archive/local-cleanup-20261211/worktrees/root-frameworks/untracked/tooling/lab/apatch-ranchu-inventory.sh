#!/usr/bin/env bash
# 用法：apatch-ranchu-inventory.sh
# 只读盘点 ANDROID_HOME/system-images 下 arm64-v8a 完整镜像（system/vendor/ramdisk/kernel）与内核版本。
set -euo pipefail
AI=${ANDROID_IMAGES:-/home/rakan/dev/android-sdk/system-images}
find "$AI" -maxdepth 4 -type d -name arm64-v8a 2>/dev/null | sort | while read -r d; do
  echo "== $d"
  ls -lh "$d" | tail -n +2 | tr -s ' ' | cut -d ' ' -f5,9
  for k in "$d"/kernel-ranchu*; do
    [ -f "$k" ] || continue
    printf 'kernel: '
    strings "$k" | grep -m1 'Linux version' || echo '(no version string)'
  done
done

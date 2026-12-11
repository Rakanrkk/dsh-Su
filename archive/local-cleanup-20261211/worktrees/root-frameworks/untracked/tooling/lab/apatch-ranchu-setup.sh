#!/usr/bin/env bash
# 用法：apatch-ranchu-setup.sh
# 从官方 android-30/default/arm64-v8a 镜像复制一套到本 profile，解出内核版本与 fstab，并用 kptools 打 KP 0.13.9。
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
SRC=/home/rakan/dev/android-sdk/system-images/android-30/default/arm64-v8a
W=$AP/ranchu
mkdir -p "$W" "$AP/kernels"
for f in system.img vendor.img ramdisk.img kernel-ranchu; do
  [ -f "$W/$f" ] || cp "$SRC/$f" "$W/$f"
done
file "$W/kernel-ranchu" "$W/ramdisk.img"
if [ ! -f "$W/Image" ]; then zcat "$W/kernel-ranchu" > "$W/Image"; fi
strings "$W/Image" | grep -m1 -E 'Linux version [0-9]' || true
rm -rf "$W/rd"; mkdir -p "$W/rd"
cd "$W/rd"
if gzip -t "$W/ramdisk.img" 2>/dev/null; then gzip -dc "$W/ramdisk.img" | cpio -idmu --no-absolute-filenames 2>/dev/null || true; else cpio -idmu --no-absolute-filenames < "$W/ramdisk.img" 2>/dev/null || true; fi
echo '--- fstab files ---'
find . -maxdepth 3 -name 'fstab*' | head -10
for f in $(find . -maxdepth 3 -name 'fstab*'); do echo "--- $f"; cat "$f"; done
cd "$AP"
if [ ! -f "$AP/kernels/ranchu-api30-patched" ]; then
  "$AP/tools/kptools-linux" -p -i "$W/Image" -k "$AP/tools/kpimg-android" -s dsh-su-apatch-lab -o "$AP/kernels/ranchu-api30-patched"
fi
"$AP/tools/kptools-linux" -l -i "$AP/kernels/ranchu-api30-patched" | sed -n '1,8p'
sha256sum "$W/Image" "$AP/kernels/ranchu-api30-patched" "$W/system.img" "$W/vendor.img" "$W/ramdisk.img"

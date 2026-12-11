#!/usr/bin/env bash
# 用法：APATCH_LOG=<log> APATCH_SECONDS=<s> apatch-ranchu-boot.sh
# 官方 android-30 一套：KP 补丁 5.4.86 ranchu 内核 + 官方 ramdisk + super/vendor virtio 直挂。
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
cd "$AP/alos"
LOG=${APATCH_LOG:-/tmp/apatch-ranchu-boot.log}
SECS=${APATCH_SECONDS:-90}
timeout "$SECS" ./bin/qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi \
  -kernel "$AP/kernels/ranchu-api30-patched" \
  -initrd "$AP/ranchu/ramdisk.img" \
  -dtb dtb/alos.dtb \
  -append "earlycon=pl011,0x09000000 console=ttyAMA0 loglevel=7 kvm-arm.mode=none androidboot.hardware=ranchu root=/dev/vda" \
  -drive "file=$AP/ranchu/system-part.img,format=raw,if=none,id=sys" \
  -device virtio-blk-device,drive=sys \
  -drive "file=$AP/ranchu/vendor-part.img,format=raw,if=none,id=ven" \
  -device virtio-blk-device,drive=ven \
  -nodefaults -nographic -serial stdio -monitor none > "$LOG" 2>&1 || true
tail -n "${APATCH_TAIL:-80}" "$LOG"

#!/usr/bin/env bash
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
cd "$AP/alos"
LOG=${APATCH_LOG:-/tmp/apatch-boot-normal.log}
SECS=${APATCH_SECONDS:-60}
timeout "$SECS" ./bin/qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi \
  -kernel "$AP/kernels/alos-6.1.145-patched" \
  -device "loader,file=comet/vendor_boot/alos-boot-normal.cpio,addr=0x44000000,force-raw=on" \
  -dtb dtb/alos.dtb \
  -append "earlycon=pl011,0x09000000 console=ttyAMA0 loglevel=7 kvm-arm.mode=none androidboot.hardware=qemu androidboot.force_normal_boot=1 androidboot.boot_part_uuid=026CA808-12CA-49B4-BC6C-74D4B182DA9B" \
  -drive "file=$AP/disks/super-wrapper.img,format=raw,if=none,id=super" \
  -drive "file=$AP/disks/metadata.img,format=raw,if=none,id=metadata" \
  -device qemu-xhci,id=xhci \
  -device usb-storage,bus=xhci.0,drive=super \
  -device usb-storage,bus=xhci.0,drive=metadata \
  -nodefaults -nographic -serial stdio -monitor none > "$LOG" 2>&1 || true
tail -n "${APATCH_TAIL:-120}" "$LOG"

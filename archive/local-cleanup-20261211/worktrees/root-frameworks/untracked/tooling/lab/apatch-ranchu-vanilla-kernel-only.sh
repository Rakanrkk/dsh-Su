#!/usr/bin/env bash
# 用法：apatch-ranchu-vanilla-kernel-only.sh
# 只 boot 原版 ranchu Image + dtb + earlycon，无 initrd/盘，验证内核串口是否可用。
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
LOG=/tmp/apatch-ranchu-vanilla-kernel-only.log
cd "$AP/alos"
timeout 20 ./bin/qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi \
  -kernel "$AP/ranchu/Image" \
  -dtb dtb/alos.dtb \
  -append "earlycon=pl011,0x09000000 console=ttyAMA0 loglevel=7" \
  -nodefaults -nographic -serial stdio -monitor none > "$LOG" 2>&1 || true
echo "== bytes: $(wc -c < "$LOG") =="
cat "$LOG"

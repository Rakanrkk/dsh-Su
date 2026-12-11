#!/usr/bin/env bash
# 用法：apatch-ranchu-vanilla-compat.sh
# 兼容性切片：原版 ranchu Image + qemu -cpu cortex-a53 + qemu-generated DTB（不喂 alos.dtb），
# 只验证原版内核在 qemu virt 平台能否输出串口。与 KP/normal boot 链无关。
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
LOG=/tmp/apatch-ranchu-vanilla-compat.log
timeout 20 "$AP/alos/bin/qemu-system-aarch64" \
  -M virt,gic-version=3 -cpu cortex-a53 -smp 2 -m 1536 -accel tcg,thread=multi \
  -kernel "$AP/ranchu/Image" \
  -append "console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=7" \
  -nodefaults -nographic -serial stdio -monitor none > "$LOG" 2>&1 || true
echo "== bytes: $(wc -c < "$LOG") =="
cat "$LOG"

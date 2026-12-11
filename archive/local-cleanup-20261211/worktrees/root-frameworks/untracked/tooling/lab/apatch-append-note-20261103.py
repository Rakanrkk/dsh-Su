#!/usr/bin/env python3
import sys
path = sys.argv[1]
with open(path, "a") as f:
    f.write("""

## 2026-11-03 ranchu 原版对照切片（结论区分）

三个受控切片，原始命令保存在 `tooling/lab/apatch-ranchu-vanilla-*.sh`，日志 `/tmp/apatch-ranchu-*.log`：

1. **严格相同命令仅换 kernel**（`apatch-ranchu-vanilla-boot.sh`）：与 `apatch-ranchu-boot.sh` 除 `-kernel` 完全一致（`-M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi -initrd ranchu/ramdisk.img -dtb dtb/alos.dtb -append "earlycon=... console=... kvm-arm.mode=none androidboot.hardware=ranchu root=/dev/vda"` + virtio system/vendor 直挂）。原版 `ranchu/Image`（SHA-256 `b5a18cd4342750cb4e0f38272e990906c520cce0187f75b0dfa5ee00a17a2671`）串口 0 字节，与 KP patched 版本一致。此切片只能证明零串口不能归因 KP 补丁本身。
2. **只加原版 Image + alos.dtb + earlycon**（`apatch-ranchu-vanilla-kernel-only.sh`）：仍 0 字节。
3. **原版 Image + qemu 生成 DTB + `-cpu cortex-a53`**（`apatch-ranchu-vanilla-compat.sh`）：完整 Linux boot（约 1.1 MB 日志），PL011 probe 成功，直到 `Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)`（此切片故意不给 root）。

**结论与不确定项**：切片 1→3 同时改变 DTB 和 CPU 两个变量，无法断言唯一根因是 alos.dtb 时钟还是 CPU 型号。alos.dtb 中 `pl011@9000000` 的 `clocks = <0x8000 0x8000>` 指向同一个 `apb-pclk` phandle——"两个 clock 必须指向不同 phandle"是假设，未证明；DT 规范允许 PL011 引用同一 fixed clock 节点。ranchu 内核在 qemu 生成 DTB + cortex-a53 下能跑通到 root mount 失败，说明该 kernel 在 virt 平台基本可用；alos.dtb + `-cpu max` 组合完全静默的根因尚未定位到唯一变量。

**后续处理**：ranchu 路线只保留本证据，不再投入补丁/DTB 追查；主线转为完整官方 Android14 Cuttlefish 同 build 镜像 + host package 路径。
""")
print("appended")

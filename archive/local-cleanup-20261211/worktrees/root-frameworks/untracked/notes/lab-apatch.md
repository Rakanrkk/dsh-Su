# APatch ARM64 测试环境（dsh-Su lab）

2026-11-03，WSL Ubuntu-24.04，工作树 root-frameworks。入口 tooling/lab/apatch.sh。

## 四级进度

| 级别 | 状态 | 证据 |
|---|---|---|
| 1 宿主工具补丁成功 | 已验证 | kptools 0.13.9 patch done rc=0，内核 6.1.145-android14-11 |
| 2 patched 内核初始化 | 已验证 | KP KernelPatch Version d09 串口输出，evidence/apatch-boot1-20261103T044848.log（12 次循环均通过） |
| 3 Android 用户空间启动 | 部分通过 | first stage init 运行并进入 ALOS recovery，evidence/gsi-boot2-recovery-20261103T053826.log；normal boot 未达成 |
| 4 App 安装与 su 授权 | 未开始 | 依赖第 3 级 normal boot |

## 运行环境

- 内核：6.1.145-android14-11-gfa1d6308d1fe-ab14691759 ARM64 Image，AluminiumOS 官方仓库。
- initramfs：comet/vendor_boot/alos.cpio 为官方原版；alos-boot.cpio 为本地精简版（去掉与内核不匹配的 modules）。
- GSI：官方 Google aosp_arm64-exp-CP41.260831.007.A3（Android 17，SDK 37），gsi/system.img 2 GiB ext4，sha256 前缀 a290e8c142675ad9。
- super 镜像：disks/super.img 6 GiB，用本地编译的 tools/bin/lpmake（AOSP partition_tools 源码编译）打包，sha256 前缀 3aa34c13d8ca6954。
- kptools 与 kpimg：官方 KernelPatch 0.13.9。superkey：dsh-su-apatch-lab。

## 第 3 级当前事实

1. GSI 直链来源：developer.android.com/topic/generic-system-image/releases 页面提供的 dl.google.com/developers/android/cinnamonbun/images/gsi/aosp_arm64-exp-CP41.260831.007.A3-16450490-9f0bfb9e.zip（1.18 GB，HTTP 200，实测 26 秒下载）。
2. ALOS 原版 cpio 是 Pixel comet recovery ramdisk：含 system/bin/recovery，modules vermagic 是 6.12-android16，与 6.1.145-android14 内核不匹配，insmod 全部 Exec format error，导致 first stage init InitFatalReboot。
3. 去掉 modules 后重试：KP 初始化正常，first stage init 运行，device-mapper ioctl 可用但 /dev/device-mapper 节点缺失（Failed to open device-mapper: No such file or directory），fallback 进 recovery，recovery 主循环运行（读亮度、清 BCB 等），health HAL 正常。
4. normal boot 缺口：device-mapper 用户空间节点、/misc 分区、normal boot 的 init.rc 链（当前 ramdisk 只有 recovery rc）。GSI system.img 已在 super 分区，但 dm-linear 未建立所以未挂载。

## 复现（当前状态，40 秒切片）

AP=/home/rakan/dev/avd/profiles/apatch
cd $AP/alos
timeout 40 ./bin/qemu-system-aarch64 -M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi -kernel $AP/kernels/alos-6.1.145-patched -device loader,file=comet/vendor_boot/alos-boot.cpio,addr=0x44000000,force-raw=on -dtb dtb/alos.dtb -append "earlycon=pl011,0x09000000 console=ttyAMA0 loglevel=7 kvm-arm.mode=none" -drive file=$AP/disks/super.img,format=raw,if=none,id=super -device virtio-blk-device,drive=super -nodefaults -nographic -serial stdio -monitor none

## 脚本接入（tooling/lab/apatch.sh）

- qemu-boot 已改为当前实测切片：ALOS patched 内核 + 精简 ramdisk + super.img，前台 40 秒；qemu-boot-bg 后台化。check/status/stop 保持原有边界（只停本 profile）。
- 2026-11-03 05:47 用脚本入口复测：KP KernelPatch Version d09、init first stage started、recovery 启动，与手工切片一致。

## 工具链（本机已就绪）

- tools/bin/lpmake：从 AOSP system/extras（partition_tools）+ system/core/fs_mgr/liblp + system/libbase + ext4_utils 源码编译，动态链接 Debian libsparse/libbase/liblog（/usr/lib/x86_64-linux-gnu/android/）。
- 源码缓存：~/dev/lpbuild/（CMakeLists 为本地最小构建文件）。
- cpio、simg2img、qemu-img、sgdisk、dtc 已通过 apt 安装。

## 关键结论与下一步

- GitLab DangerousAndroid/alos-gsi 不存在（API 404，非限流），不再作为路径。
- 官方 Google GSI 直链可用且已验证，super.img 已构建。
- 下一步收敛到一条链：补 normal boot 用户空间（device-mapper 节点 + normal init.rc）或改用 Cuttlefish 官方 ramdisk+kernel 组合，使 super 分区的 GSI 通过 dm-linear 挂载为 /system，进入 normal boot。APatch manager APK 已在 blobs/，第 4 级等 normal boot 通过后安装。

## 协调边界

- 只使用 profiles/apatch/ 和端口 5588（预留）；不碰其他框架 profile、共享 SDK、物理设备、kill-server。
- QEMU TCG 2 核 1536 MB；单实例串行启动，不并发冷 boot 同一输入。
- 主区约束：不为验证不通过的路径反复启动；新输入（新 ramdisk / 新 GSI / 新内核配置）才重试。

## 2026-11-03 当前状态

- 启动脚本当前使用 `androidboot.hardware=qemu androidboot.force_normal_boot=1 androidboot.boot_devices=4010000000.pcie`，不再设置 `androidboot.boot_part_uuid`。lowercase UUID 仍不能匹配，因为 guest `/sys/class/block/sda1/uevent` 没有 `PARTUUID`，详情和探针日志见下方历史记录。
- 原 `super-wrapper.img` 的 GPT 分区起点为 1 MiB，但分区内容全零；已先备份，再将 6 GiB `super.img` 写入分区。备份路径 `/home/rakan/dev/avd/profiles/apatch/evidence/backups/20261103T-super-wrapper-before-copy/super-wrapper.img`，SHA-256 `d6e7aad05c56a35b5dcb6d1ef42f48b8d750de5b034daffd473f2b3552ac1eb4`；当前 wrapper SHA-256 `8018add1adfc8e5ceca67a9be13d8bb75bcbb5cf90c884d74151b889b3fb7ef3`。
- `apatch-boot7-super-populated-20261103.log` SHA-256 `e188f07309612cf07ea04160aca3179a0c0b6cbbca63245ae70fd3a6354ed807`：first stage 已创建 `/dev/block/dm-0` 上的 system 逻辑分区并挂载 `/system`。下一阻塞在 second stage：缺默认 fstab，随后缺 `/vendor/etc/selinux/plat_sepolicy_vers.txt`，SELinux policy 加载失败并自动重启。Android 完整启动、APatch manager 和 `su` 尚未验证。
- timeout 后 ARM64 QEMU 已退出；未连接设备，也未重启共享 ADB。当前 boot 输入：patched kernel SHA-256 `b24751170b853754e14dd9e5e530ed6afcbeece92ea1545333e1de6a40662d2f`，ramdisk `0ca1285df24a78c0339285082f29ba4fbb3ffaf8d58858fbe1f0d2cc66a063c6`，metadata `ffc35669a10c57b5cfe36d8b3496ae092ee58d0b437a14aa49e2d03adb7348e1`。

## 2026-11-03 官方 android-30 一套与 ranchu 内核 KP 补丁

- 本机 SDK 只有一套完整 arm64 官方镜像：`system-images/android-30/default/arm64-v8a`（system.img 3.1G、vendor.img 49M、ramdisk.img 1.7M、kernel-ranchu）。已复制到 `profiles/apatch/ranchu/`（只读复制，不动共享 SDK）。
- KernelPatch 0.13.9 官方 README：仅 arm64，Linux 3.18–6.6，需 `CONFIG_KALLSYMS`。该内核实测 5.4.86-android11-2，在支持范围内；kptools 补丁成功（KP d09），产物 `kernels/ranchu-api30-patched` SHA-256 `7c66a64998e7a334e9dcb60b919da721672a9d5074bdada727428b703743abc7`；输入 Image SHA-256 `b5a18cd4342750cb4e0f38272e990906c520cce0187f75b0dfa5ee00a17a2671`，ramdisk `74a3ce3aa051f670fef4d70049b4e2f8080d1a9477465e68d847d5971f16fd34`，system.img `b9879a686e47e26d1ba1c2f2eafd417e5f9415d68a4e03a0c2adae47f3fb53ec`，vendor.img `42fea0d227f36a51cea5a66d79f6d624d9423732f4eb646c3565e3ad40ff333d`。
- 官方 vendor 分区含 `precompiled_sepolicy`、`plat_sepolicy_vers.txt`，second stage 的 SELinux 产物是官方配套，不需要手编策略。system.img/vendor.img 均为 GPT 包装：vendor 1 号分区即 ext4（已剥出 `vendor-part.img`）；system 的 2 号分区 `super`（起始扇区 4096）是动态分区 LP 容器（剥出为 `ranchu/system-part.img`）。
- 受控启动 `apatch-ranchu-boot1-20261103.log`（`-M virt` + 补丁内核 + 官方 ramdisk + super/vendor virtio 直挂 + `root=/dev/vda androidboot.hardware=ranchu`）串口零输出。从内核内嵌 ikconfig 判断：`CONFIG_SERIAL_AMBA_PL011=y` 存在，但无 `CONFIG_VIRTIO_BLK`/`CONFIG_VIRTIO_MMIO`，`CONFIG_GOLDFISH` 未启用——API30 ranchu 内核缺 virtio 块驱动，当前 virt+virtio 直挂路径没有对应传输层，这是本轮确切缺口；未证明 `-M virt` 本身不可用。
- 缺口与候选：要么换带 virtio 的官方内核源（如 GKI android11-5.4 通用 Image，仍 ≤6.6 可 KP），要么按 ranchu/qemu-goldfish 机器参数复现传输层。无现成带 virtio 的 5.4 内核缓存；不建议为 7.3 等新内核投入（KP 不支持）。QEMU 已退出，无残留进程；未触碰其他 profile、设备与共享 ADB。

## 2026-11-03 PARTUUID 启动尝试

- 单次受控 QEMU 调用：`tooling/lab/apatch-boot-once.sh`，90 秒上限。实际输入为 patched `kernels/alos-6.1.145-patched`、`alos/comet/vendor_boot/alos-boot-normal.cpio`、`alos/dtb/alos.dtb`、`disks/super-wrapper.img` 和 `disks/metadata.img`；串口日志：`/home/rakan/dev/avd/profiles/apatch/evidence/apatch-boot4-partuuid-20261103.log`，SHA-256 `c7726577ba05dcc91cd3338ceae5e803658c3d1618c72db4589e52e7810e0147`。
- cmdline 含 `androidboot.hardware=qemu androidboot.force_normal_boot=1 androidboot.boot_part_uuid=026CA808-12CA-49B4-BC6C-74D4B182DA9B`。`sgdisk -i 1 super-wrapper.img` 确认该 GPT 分区 GUID 与传入值相同，分区名为 `super`；串口确认 `sda: sda1` 已出现。
- 新阻塞：first stage 等待 10 秒后报 `boot partition not found after polling timeout`，继而 `Failed to create devices required for first stage mount` 并 `InitFatalReboot`。日志中没有 `Boot device ... found via partition UUID`。因此 PARTUUID 还未被 Android 的 uevent 路径匹配，super 逻辑分区尚未开始挂载；不是此前单纯缺 `/dev/block/by-name/super` 的阶段。
- init 源码 `uevent_listener.cpp` 将 `PARTUUID=` 值原样保存；`devices.cpp` 以 `uevent.partition_uuid != boot_part_uuid_` 逐字节比较，没有大小写归一化。小写 UUID 复测仍报同一超时，见 `apatch-boot5-partuuid-lowercase-20261103.log`（SHA-256 `b6f5f59a97c96afe1d2553857f3512710c3f77c9fe1cb25f043dff554175789e`）。最小 guest 探针 `apatch-uevent-probe-20261103.log`（SHA-256 `f6c01460c509cb68de264015768eb8ebb940e23d2bb0e244e08d8e2dc106ec4b`）实测 `/sys/class/block/sda1/uevent` 有 `DEVNAME=sda1`、`PARTNAME=super`，没有 `PARTUUID`；路径探针 `apatch-uevent-probe-path-20261103.log`（SHA-256 `41c43ca80cecd966c59751157ab1d6fda453ffdd8b83cbc0792ddc01ffca1e6b`）显示其父路径在 `/devices/platform/4010000000.pcie/.../host0/...`。根因是 guest kernel uevent 缺少 PARTUUID 字段，大小写不是根因；探针脚本已清理。
- 一次脚本调用内，guest 因 `InitFatalReboot` 自动重启多次；90 秒 timeout 结束后检查不到仍存活的 `qemu-system-aarch64` 进程。未留下本次 QEMU；没有重启共享 ADB，也未连接设备。
- 输入 SHA-256：`super-wrapper.img` `d6e7aad05c56a35b5dcb6d1ef42f48b8d750de5b034daffd473f2b3552ac1eb4`；`alos-boot-normal.cpio` `0ca1285df24a78c0339285082f29ba4fbb3ffaf8d58858fbe1f0d2cc66a063c6`；patched kernel `b24751170b853754e14dd9e5e530ed6afcbeece92ea1545333e1de6a40662d2f`。脚本与既有实验资产保持未跟踪状态。


## 2026-11-03 ranchu 原版对照切片（结论区分）

三个受控切片，原始命令保存在 `tooling/lab/apatch-ranchu-vanilla-*.sh`，日志 `/tmp/apatch-ranchu-*.log`：

1. **严格相同命令仅换 kernel**（`apatch-ranchu-vanilla-boot.sh`）：与 `apatch-ranchu-boot.sh` 除 `-kernel` 完全一致（`-M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi -initrd ranchu/ramdisk.img -dtb dtb/alos.dtb -append "earlycon=... console=... kvm-arm.mode=none androidboot.hardware=ranchu root=/dev/vda"` + virtio system/vendor 直挂）。原版 `ranchu/Image`（SHA-256 `b5a18cd4342750cb4e0f38272e990906c520cce0187f75b0dfa5ee00a17a2671`）串口 0 字节，与 KP patched 版本一致。此切片只能证明零串口不能归因 KP 补丁本身。
2. **只加原版 Image + alos.dtb + earlycon**（`apatch-ranchu-vanilla-kernel-only.sh`）：仍 0 字节。
3. **原版 Image + qemu 生成 DTB + `-cpu cortex-a53`**（`apatch-ranchu-vanilla-compat.sh`）：完整 Linux boot（约 1.1 MB 日志），PL011 probe 成功，直到 `Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)`（此切片故意不给 root）。

**结论与不确定项**：切片 1→3 同时改变 DTB 和 CPU 两个变量，无法断言唯一根因是 alos.dtb 时钟还是 CPU 型号。alos.dtb 中 `pl011@9000000` 的 `clocks = <0x8000 0x8000>` 指向同一个 `apb-pclk` phandle——"两个 clock 必须指向不同 phandle"是假设，未证明；DT 规范允许 PL011 引用同一 fixed clock 节点。ranchu 内核在 qemu 生成 DTB + cortex-a53 下能跑通到 root mount 失败，说明该 kernel 在 virt 平台基本可用；alos.dtb + `-cpu max` 组合完全静默的根因尚未定位到唯一变量。

**后续处理**：ranchu 路线只保留本证据，不再投入补丁/DTB 追查；主线转为完整官方 Android14 Cuttlefish 同 build 镜像 + host package 路径。

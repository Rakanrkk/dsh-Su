# APatch 测试环境（dsh-Su lab）

2026-11-03，WSL Ubuntu-24.04 / Windows x64。入口：`tooling/lab/apatch.sh`。

## 结论

- APatch/KernelPatch 官方仅支持 ARM64；Android Emulator 37.2.13 在 x86_64 host 官方拒绝 arm64 镜像。本机可行的执行路线是 qemu-system-aarch64（TCG）+ 干净 GKI 内核 + Android GSI，其两块素材在本机网络拿不到（官方唯一下载源不可达），已作为明确缺口记录。
- 已完成并验证的可执行切片：官方 kptools 0.13.9 在 x86_64 WSL 上对 arm64 Android 内核打 KernelPatch 成功（`patched=true`），补丁工具链、qemu 运行时、APatch manager APK、GSI vbmeta 全部就位并校验。
- 没有 APatch 成功的结论：x64 adbd root、SDK ranchu 内核补丁都不代表 APatch 可用；APatch 的运行验证必须等 GKI+GSI 在 qemu 里 boot 后测 su/supercall。

## 官方支持事实

| 项目 | 事实 | 来源 |
|---|---|---|
| APatch 架构 | 仅 ARM64 | https://github.com/bmax121/APatch README（"Only supports the ARM64 architecture"） |
| APatch 内核版本 | Android kernel 3.18 - 6.12 | 同上 |
| 内核配置要求 | `CONFIG_KALLSYMS=y`（`KALLSYMS_ALL=n` 仅初始支持） | 同上 |
| KernelPatch 架构 | 仅 arm64 | https://github.com/bmax121/KernelPatch README |
| KernelPatch 内核版本 | Linux 3.18 - 6.6（理论） | 同上 |
| 主机侧补丁工具 | kptools 有 linux-x86_64 官方二进制，可对 arm64 内核打补丁 | https://github.com/bmax121/KernelPatch/releases/tag/0.13.9 资产清单 |
| manager APK | 仅官方 Releases 分发 | APatch README（"The only way to download the latest APK is from the Releases Section"） |

## 已验证切片（2026-11-03 实测）

1. **补丁链端到端**：`kptools-linux -p -i Image-android30-arm64 -k kpimg-android -s <skey> -o Image-patched` 退出 0。内核 `5.4.86-android11-2`（SDK android-30 arm64 的 kernel-ranchu 解压，gzip arm64 Image）。kallsyms 符号全部解析（含 `kallsyms_lookup_name`、`__cfi_slowpath`），产物 `patched=true, arch=arm64, kpimg 0xd09`。重复运行幂等。
2. **素材与校验**（`~/dev/avd/profiles/apatch/`）：
   - `tools/kptools-linux` sha256 `6b9a56ac7db12ae1b76e6580ee52784019d6766453505d491a1ae39263205956`
   - `tools/kpimg-android` sha256 `eb2e3d16fe69410150efcf6f9425baf8cad9ac0c39f051fc8b40ce57c7143adb`
   - `blobs/APatch_11282_e8e4651_HEAD-release-signed.apk`（11282，2026-10-15）sha256 `d6bf0dbcab95fb9a3aa111c35efd945267bcce3a41377c3297c3c1a9eab421a5`
   - `blobs/vbmeta.img` sha256 `f6da5489fd877cb69cf61fa721cfd6d77e530084aefe9b96664f818947ff61f6`（dl.google.com GSI 官方 vbmeta，禁 verity/verification 用）
   - `kernels/Image-android30-arm64`（SDK 原内核解压）与 `kernels/Image-patched`
   - 校验值全部来自对应 release 的官方 digest 元数据。
3. **qemu 运行时**：`~/dev/qemu-local/`，qemu-system-aarch64 8.2.2（Ubuntu noble 官方 deb，`apt-get download` + `dpkg-deb -x` 用户态解包；本机 sudo 不免密，未动系统）。`--version` 可运行。
4. **AVD profile**：`~/dev/avd/profiles/apatch/dsh-su-apatch.{ini,avd}`（android-30 arm64-v8a，端口 5588 预留）。

## 硬限制与失败记录

- **Emulator arm64 官方边界**：emulator 37.2.13 启动 arm64 AVD 直接 FATAL：`Avd's CPU Architecture 'arm64' is not supported by the QEMU2 emulator on x86_64 host. System image must match the host architecture.`。包内无独立 qemu 后端，无旁路 flag；AVD 仅作 profile 占位与未来 ARM host 迁移。
- **SDK ranchu 内核不能承载 GSI**：`kptools -f` dump ikconfig 实证 `CONFIG_VIRTIO_BLK=n`、`CONFIG_VIRTIO_PCI=n`、`CONFIG_VIRTIO_MMIO=n`、`CONFIG_GOLDFISH=n`——qemu `-M virt` 下没有可挂 system.img 的块设备驱动；`SERIAL_AMBA_PL011=y`、`CONFIG_PCI_HOST_GENERIC=y`（console 可用）。
- **GKI boot.img 唯一官方源不可达**：ci.android.com（aosp_gki-arm64 的 boot-img.tar.gz）Windows 侧连接被关闭、WSL 侧 000，双侧实证网络封锁。
- **GSI 无静态直链**：developer.android.com/gsi 重定向到 topic/generic-system-image，页面只有 vbmeta.img 直链；`dl.google.com/developers/android/gsi/` 404。GSI 主镜像官方下载入口缺失。
- **GitHub release CDN 大文件不稳**：APatch APK 6.7MB 传输两次 SSL 断连后第三次成功；脚本已带 `--retry 3 -C -`。
- **sudo 需要密码**：apt 安装 qemu 不可行，改用户态解包（见上）。

## 缺口（接续时的精确阻塞点）

1. **干净 GKI arm64 内核 Image**：任一渠道（ci.android.com 可达时取 aosp_gki-arm64 对应版本 boot.img 解出 kernel；或官方 GitHub 镜像）。KernelPatch 官方 release 提供 android12-5.10 至 android16-6.12 的 kernelpatch.ko，选这些版本兼容性有官方背书。拿到后放 `~/dev/avd/profiles/apatch/kernels/gki-Image`，`apatch.sh patch` 改指向后重打补丁。
2. **GSI arm64 镜像**：Android 12/13 userdebug GSI（链接官方页面但页面无直链）。拿到后放 `~/dev/avd/profiles/apatch/blobs/gsi-arm64.img`（sparse 需 simg2img 转 raw）。
3. 两块素材就位后 `APATCH_GKI_KERNEL=... APATCH_GSI=... tooling/lab/apatch.sh qemu-boot` 即可启动验证；qemu-boot 的 `-append`/AVB 处理是未实测骨架，需按 GKI 内核 boot 参数调整（androidboot 变量、vbmeta --disable-verification 路径）。

## 未测项

- qemu 启动 patched GKI 内核 + GSI（素材缺失，从未运行）。
- boot 后 KernelPatch supercall、APatch manager 安装与 su 授权。
- DshProcess root 进程归属在 APatch 环境的行为（dsh-Su 主目标，依赖上一项）。
- GKI boot.img 拿到后的 kptools 补丁（5.10+ GKI 与 5.4 ranchu 的符号布局不同，未验证）。

## 资源与并行协调

- operator 实例：`~/dev/avd/dsh-su-root-api36`（x86_64 api36，端口 5580）、`~/dev/avd/profiles/dsh-su-kernelsu-api36`。本 lab 不读写上述目录，只看存在性。
- 本 lab 独占：`profiles/apatch/`、端口 5588、`~/dev/qemu-local/`、SDK android-30 arm64 镜像（只安装不修改）。
- qemu-boot 约定 `-m 1536 -smp 2`（与 emulator-lab 一致）；TCG 满仿真会持续吃满分配的核，长跑前与 operator 错峰。
- 停止方式只用 `apatch.sh stop`（校验 pid 后 kill）；不 kill 其他实例、不 kill-server、不接物理设备。

## 脚本用法

```bash
source tooling/env.sh
tooling/lab/apatch.sh setup      # qemu + 素材 + AVD（幂等，全部 sha256 校验）
tooling/lab/apatch.sh patch      # SDK arm64 内核 -> Image-patched（幂等）
tooling/lab/apatch.sh check      # 素材/补丁/qemu 状态
tooling/lab/apatch.sh qemu-boot  # 素材齐备时启动；缺什么报什么
tooling/lab/apatch.sh status|stop
```

superkey 通过 `APATCH_SKEY` 覆盖，默认 `dsh-su-apatch-lab`（lab 测试值）；qemu-boot 实际以 GKI 内核重打补丁时同步更新。

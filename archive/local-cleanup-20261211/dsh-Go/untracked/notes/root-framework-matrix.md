# Root 框架模拟器测试矩阵（dsh-Su）

- 证据访问日期：2026-11-03。来源均为官方仓库/官方文档，URL 随条目给出。
- 目标环境：Windows x86_64 + WSL Ubuntu 24.04（KVM 可用），Android 16 API 36 AOSP x86_64 AVD（emulator-5580 运行中），Magisk v31.1 正按官方流程安装。
- 边界：本文只做资料调查。模拟器 `adb root` 属于调试能力，不算任何框架的真实安装/测试结果；下文各框架状态均区分"已确认（官方证据）"与"待验证（未执行）"。本次未执行 adb/模拟器/挂载/安装/删除/提交/推送。

## 一、总矩阵

| 框架 | 官方仓库 | 最新版本（2026-11-03） | CPU ABI 支持 | x86_64 AVD 可测性 |
|---|---|---|---|---|
| Magisk | https://github.com/topjohnwu/Magisk | v31.1 | AVD 流程官方覆盖 x86_64；APK 内含多 ABI lib（arm64-v8a 等由 APK 内 lib 目录为准） | 直接可测，唯一有官方 AVD 安装脚本的框架 |
| KernelSU | https://github.com/tiann/KernelSU | v3.3.1 | LKM 预编译：aarch64 + x86_64（KMI 全覆盖）；ksud 另有 riscv64 | 可测，但官方无 AVD 安装工具，集成路径待验证 |
| KernelSU Next | https://github.com/KernelSU-Next/KernelSU-Next | v3.4.2（33355） | aarch64 + x86_64（README 明示）；LKM 预编译双架构全覆盖 | 可测，同上待验证；另有 x86_64 新内核 panic 官方警告 |
| SukiSU Ultra | https://github.com/SukiSU-Ultra/SukiSU-Ultra | v4.3.0（41100） | arm64-v8a、armeabi-v7a（裸）、x86_64（部分）（README 原话）；LKM 预编译 aarch64 + x86_64 全 KMI | 可测，同上待验证 |
| APatch | https://github.com/bmax121/APatch | 11282 | 仅 ARM64（官方 README 与官方文档双源确认） | 不可测：x86_64 无官方支持；ARM64 需另建环境（见第六节） |

## 二、Magisk（唯一官方支持 AVD 的框架）

- 官方仓库与文档：https://github.com/topjohnwu/Magisk 、https://topjohnwu.github.io/Magisk/
- CPU ABI：AVD 流程经官方 CI 脚本在 x86_64 模拟器上端到端验证（scripts/avd.sh 即 Magisk 自身 CI 测试脚本）；完整 ABI 矩阵以 APK 内 lib/ 目录为准。
- Android/内核要求（AVD 语境）：官方脚本注释明示支持 API 24–36（`scripts/avd_patch.sh` 头部）。
- 官方 AVD 安装工具（已确认，仓库 scripts/ 目录，经 GitHub API 枚举+读取原文）：
  - `scripts/avd_patch.sh`：patch 系统镜像目录里的 `ramdisk.img`（magiskinit 注入），用法 `./build.py patch --avd path/to/ramdisk.img`，patch 后冷启动生效。这是持久安装路径，不依赖 `adb root`。
  - `scripts/avd_setup.sh`：运行期辅助（停 zygote、模拟 Magisk 启动、装管理器），用于开发/模块测试。
  - `scripts/avd.sh`：CI 端到端测试脚本（avdmanager 建 AVD，参数含 `-read-only -no-snapshot`，跑完整 Magisk 集成测试）。
  - `scripts/cuttlefish.sh`：官方 Cuttlefish 测试脚本。
- 版本证据：release 资产 `Magisk-v31.1.apk`（GitHub API，2026-11-03）。
- AVD 安装流程（用户正在执行，2026-11-03 状态：进行中，结果待验证）：启动 AVD → `./build.py patch --avd <系统镜像目录>/ramdisk.img` → 关闭模拟器 → 冷启动 → 管理器显示正常即持久 root。
- 并发隔离：每个实例独立 AVD（独立 userdata）；patch 写在各自 AVD 引用的系统镜像副本上（见第四节）。
- 测试项目：见第五节通用清单；Magisk 特有项——模块（传统 Magic Mount）、`magisk --stop` 卸载、ramdisk 恢复（重装系统镜像或删 AVD 重建）。

## 三、KernelSU / KernelSU Next / SukiSU Ultra（内核方案组）

三者同源（SukiSU fork 自 KernelSU，Next 亦基于 KernelSU），官方文档对模拟器的推荐一致：

> "If your device is a mobile phone, we recommend that you prioritize LKM mode. If your device is an emulator, WSA, or Waydroid, we recommend that you prioritize GKI mode." —— https://kernelsu.org/guide/installation.html（已确认，2026-11-03）

### 3.1 KernelSU（tiann/KernelSU）

- 官方文档：https://kernelsu.org/
- 版本：v3.3.1（release 资产 `KernelSU_v3.3.1_32680-release.apk`，2026-11-03）。
- CPU ABI（已确认，release 资产枚举）：LKM 预编译 `.ko` 覆盖 `lkm-x86_64-android12-5.10` 至 `lkm-x86_64-android17-6.18`（aarch64 同列）；主机工具 `ksud-x86_64-unknown-linux-musl`、`ksud-x86_64-pc-windows-gnu.exe`。
- x86_64 专项（已确认，官方文档 https://kernelsu.org/guide/x86_64-support.html ）：新版内核 syscall 表加固（上游 commit 1e3ad78）使 syscall hook 失效，需二选一：内核编译选项 `KSU_X86_PATCH_SYSCALL_DISPATCHER`（3.3.0+，推荐）或内核源码补丁 + cmdline `syscall_hardening=off`；官方安全警告：两法均削弱侧信道缓解，仅用于测试环境。
- 模式：LKM（不改内核，manager/ksud 把 `.ko` 打进 boot 镜像）；GKI（整换内核 boot.img）。
- 预编译内核现状（已确认，v3.3.1 release 资产枚举）：当前 latest release 只含 LKM `.ko` + ksud/ksuinit，**无 GKI boot.img 资产**；GKI 内核需自编译或取 CI artifact（渠道待验证）。
- AVD 集成路径（待验证，官方无 AVD 专用工具）：AVD 没有 boot.img，`ksud boot-patch` 不直接适用。候选方向：
  1. 用 magiskboot patch AVD `ramdisk.img`：注入 ksuinit + 开机 insmod x86_64 LKM（结构上复用 Magisk avd_patch 的容器思路）。
  2. `emulator -kernel` 换内核 + 合并 ramdisk（风险：AVD 用 goldfish 内核，含 goldfish pipe 等专用驱动，纯 GKI 内核未必能启动 AVD）。
  3. 改用 Cuttlefish（有完整 boot.img，支持 fastboot 流程，见第七节）。
- 核心技术风险（待验证）：release `.ko` 按 GKI KMI 编译，vermagic 需与 AVD goldfish 内核版本串精确匹配才可加载；API 36 AVD 实际内核版本需 `uname -r` 确认。不匹配时需 `--force-vermagic` 类手段或自编译——均未验证。

### 3.2 KernelSU Next

- 官方仓库/网页：https://github.com/KernelSU-Next/KernelSU-Next 、https://kernelsu-next.github.io/webpage/
- 版本：v3.4.2（资产 `KernelSU_Next_v3.4.2_33355-release.apk`，2026-11-03）。
- CPU ABI（已确认，README + release 资产）："Supported architectures: `arm64-v8a` and `x86_64`"；LKM `.ko` 双架构覆盖 android12-5.10 → android17-6.18；另发布各 KMI 的 susfs_guard LKM。
- 内核范围（README 原话）：4.4 – 6.18；5.10+（GKI 2.0）支持预编译镜像与 LKM/KMI。
- x86_64 官方警告（README 原话，2026-11-03）："Recent kernel versions have implemented a breaking change causing KernelSU Next to fail and potentially trigger a kernel panic on `x86_64`! Check the website for more info!"——与上游 syscall 加固问题同源；官网主页与安装页未见该警告的展开页，详情渠道待验证。
- 特性（README）：SUSFS LKM 内置加载、metamodule、Magic Mount/OverlayFS 双挂载切换、模块备份恢复、App Profile。
- AVD 集成路径：同 3.1，待验证；同样受 goldfish 内核 vs GKI KMI 的 vermagic 风险约束。

### 3.3 SukiSU Ultra

- 官方仓库/网站：https://github.com/SukiSU-Ultra/SukiSU-Ultra 、https://SukiSU.org
- 版本：v4.3.0（资产 `SukiSU_v4.3.0_41100-release.apk`，2026-11-03）。
- CPU ABI（README 原话）："Currently, only `arm64-v8a`, `armeabi-v7a (bare)` and `X86_64` (some) are supported."
- LKM 预编译（已确认，双源）：
  - 官方安装页原话："Release builds ship prebuilt modules for these KMIs (each for aarch64 and x86_64): `android12-5.10`, `android13-5.10`, `android13-5.15`, `android14-5.15`, `android14-6.1`, `android15-6.6`, `android16-6.12`, `android17-6.18`"——https://sukisu.org/guide/installation
  - release 资产枚举：`lkm-aarch64-*` 与 `lkm-x86_64-*` 全 KMI 对齐（2026-11-03）。
- 内核范围（README）：GKI 2.0（5.10+）为主；4.14+ 需手动编译；3.x 经 backport 可支持。
- 预编译 GKI 内核仓库（README 指向）：ShirkNeko/GKI_KernelSU_SUSFS、MiRinFork/GKI_SukiSU_SUSFS。已确认其 README 面向真机 GKI（ShirkNeko 版注明面向 ColorOS14/15 类设备），资产未标注 x86_64 构建——对 AVD 不适用（待验证项：是否存在 x86_64 构建，2026-11-03 未见）。
- 特有项：KPM（基于 KernelPatch，需内核 `CONFIG_KPM=y`；非 GKI 另需 `CONFIG_KALLSYMS=y`、`CONFIG_KALLSYMS_ALL=y`）、内置 susfs 管理。
- AVD 集成路径：同 3.1，待验证（x86_64 LKM 已有官方预编译，是三者中对 x86_64 AVD 证据最完整的）。

## 四、可并发配置与实例隔离

已确认（Android 官方模拟器文档 https://developer.android.com/studio/run/emulator-commandline ，2026-11-03）：

- 多实例即多 AVD 并发：每个 AVD 名对应独立数据目录（`~/.android/avd/<name>.avd/`，含独立 `userdata-qemu.img`），同一系统镜像可被多个 AVD 复用；镜像本体只读，写入落在各 AVD 的 userdata/副本。
- 端口：console 默认从 5554 起、adb 从 5555 起（现用实例 5580 符合自动分配段）；可用 `-ports <console>,<adb>` 显式钉死，避免并发冲突。
- 快照：`-no-snapshot` / `-no-snapshot-load` / `-no-snapshot-save` 控制冷启动与状态落盘；`avd snapshot save <name>` 命名快照，用于回滚到"刚装完框架"的基线。
- `-writable-system`：临时可写 system 分区（调试用）；Magisk 的 ramdisk patch 修改的是 AVD 系统镜像目录内 `ramdisk.img`，注意该目录若被多个 AVD 共享会互相覆盖——隔离做法是每框架复制一份系统镜像目录或用各自 SDK 镜像包。
- 加速：`-accel check` 验证 KVM；多实例共享宿主 KVM，用 `-cores`、`-memory` 控制每实例配额。

建议并发布局（本机，待执行验证）：

| 实例 | AVD 名建议 | 端口 | 用途 |
|---|---|---|---|
| 现有 | （现有 API 36 AOSP） | 5580 | Magisk 官方流程安装（进行中） |
| KSU | api36-ksu | 5602/5603 | KernelSU LKM 集成 |
| KSU-Next | api36-ksunext | 5604/5605 | Next + SUSFS |
| SukiSU | api36-sukisu | 5606/5607 | SukiSU + KPM |

同一框架新旧版本对比用命名快照（装完基线 snapshot 后升级测试）。

## 五、测试项目（每框架通用清单）

1. 安装识别：管理器 APK 安装、首页状态（工作/未安装/不支持）与预期一致。
2. root 授予：`su` 可用；dsh-Su 申请 root 走各框架授权面（Magisk 授权对话框 / KSU App Profile / Next allowlist / SukiSU App Profile）。
3. 持久性：冷启动（`-no-snapshot`）重启后 root 仍有效；patch 未丢失。
4. 模块系统：装一个最小模块（service.sh 触达文件落盘）验证挂载层——Magisk 传统 mount / Next 的 Magic Mount 与 OverlayFS 切换 / KSU metamodule（官方要求 /system 类模块需装 meta-overlayfs）。
5. DSH 运行时目标（对齐 notes/ROOT_RUNTIME_PLAN.md）：以真实 root 跑 chroot 优先验证；验证进程归属（root 下 `DshProcess.kt` 依赖 App UID 的识别/信号逻辑失效点）、停止清理与文件属主。
6. 挂载清理：对照 notes/probes/incident-root-cause.md 的挂载泄漏教训，验证框架 umount/unmount 路径不留残留挂载（黑屏事故回归项）。
7. 卸载恢复：各框架卸载路径（Magisk 恢复原 ramdisk；KSU 组还原 boot/镜像；删 AVD 重建作为兜底）。
8. 可选（非 DSH 目标）：SUSFS/隐藏类能力只做冒烟，不深入。

## 六、APatch：官方确认 ARM64-only 与替代路线

已确认（2026-11-03，双源）：

- 官方 README：**"Only supports the ARM64 architecture."**、**"Only supports Android kernel versions 3.18 - 6.12"**、内核需 `CONFIG_KALLSYMS=y`（`CONFIG_KALLSYMS_ALL=y` 或初版支持）——https://github.com/bmax121/APatch
- 官方文档安装页重复同一声明：**"Only supports ARM64 architecture."**，patch 工具为 KernelPatch 的 `kptools`（unpack → `-p --image kernel --skey <SuperKey> --kpimg kpimg-android --out` → repack），flash 走 `fastboot flash boot`——https://apatch.dev/install.html
- 结论：x86_64 AVD 上不存在 APatch 官方支持路径；当前矩阵中 APatch 不占用 x86_64 实例。
- 观察（不改变结论）：KernelPatch 0.13.9 release 资产含 `kpimg-x86`、`kptools-linux` 及各 KMI `kernelpatch.ko`（未标架构）；APatch 官方声明仍是 ARM64 only，以官方声明为准。

ARM64 环境可执行路线（全部未验证，仅路线）：

1. ARM 真机（内核 3.18–6.12、解 BL）：官方安装路径完整可用，kptools patch boot.img → fastboot flash。
2. arm64 Linux 主机 + Cuttlefish arm64 guest：Android 官方文档确认 Cuttlefish 可"locally (on Linux x86 and ARM64 machines)"运行（https://source.android.com/docs/devices/cuttlefish ，2026-11-03）。Cuttlefish 有完整 boot.img 且支持 fastboot 流程，是 APatch 唯一能走官方 patch→flash 链路的虚拟化形态。约束：宿主需 KVM——AWS Graviton metal 类裸金属实例可满足；普通 arm64 云 VM（如 Oracle Ampere A1）nested KVM 可用性需逐一确认。
3. Mac Apple Silicon：无原生 Android arm64 模拟器宿主（Android Emulator arm64 镜像面向 arm64 Linux/macOS 主机，Mac 侧需先跑 Linux arm64 VM 且嵌套虚拟化受限）——优先级最低。

若采用路线 2，需先解决：arm64 Cuttlefish 镜像获取（AOSP CI / Android 官方源）、KVM 可用性验证、`kptools-linux`（aarch64 构建确认）。全部列为待验证，不作为已完成项。

## 七、Cuttlefish 备选底座（内核方案组的"真 boot.img"路径）

- 官方文档：https://source.android.com/docs/devices/cuttlefish （已确认存在，2026-11-03）：本地支持 Linux x86 与 ARM64 宿主，远程可部署于第三方云（Google Cloud Engine 等）。
- 对 KernelSU/Next/SukiSU 的价值：Cuttlefish 走完整 boot.img/fastboot 链路，KSU 组官方文档的 LKM/GKI 安装流程（boot-patch、fastboot flash boot）可原样执行，绕开 AVD 无 boot.img 的结构限制；官方还支持多实例（`launch_cvd` 实例参数，细节待验证）。
- 本机可行性待验证：WSL2 内 nested KVM 运行 Cuttlefish；内存与磁盘配额。

## 八、待验证清单（下一步实测顺序）

1. `uname -r` 确认 API 36 AVD 内核版本与 KMI（决定 x86_64 LKM 选型；Magisk avd_patch.sh 声明支持到 API 36，安装结果以用户当前安装为准）。
2. Magisk 官方流程完成与验收（进行中）。
3. x86_64 LKM `.ko` 在 AVD goldfish 内核上的 vermagic 兼容性（KernelSU/Next/SukiSU 共同风险；失败则评估自编译 goldfish 内核或转 Cuttlefish）。
4. ramdisk.img 容器式注入 ksuinit+insmod 的可行性（候选方向 1）。
5. Cuttlefish 在 WSL2 nested KVM 下的运行（内核方案组的完整 boot.img 路线）。
6. ARM64 主机 + Cuttlefish arm64 的 APatch 路线（先验证宿主 KVM 与镜像获取）。

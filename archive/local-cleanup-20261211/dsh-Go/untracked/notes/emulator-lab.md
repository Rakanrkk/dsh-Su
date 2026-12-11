# 模拟器实验室（root runtime 验证台）

2026-11-03 建立并完成首轮低资源与能力探针验证。脚本：`tooling/emulator-lab.sh` + `tooling/lab/`。

## 用途与边界

- 只服务 dsh-su-* 专用 AVD（名称强制前缀校验）；所有 ADB 操作固定 `-s emulator-5580`，先校验 AVD 名与 `ro.kernel.qemu=1`。
- 物理设备完全禁止；WSL 5037 共享 ADB server 不做 kill-server。
- 兄弟实验室 guest（KernelSU 5582、Next 5584、SukiSU 5586、APatch 5588）不操作。
- 共享 SDK system-image 的 ramdisk.img 已是 Magisk 版（rootAVD 产物）；其他 profile 用 pristine 备份 `~/dev/avd/backups/20261102T194623Z/ramdisk.img`，绝不并发改共享镜像。
- 允许破坏模拟器，不允许影响 WSL 宿主。

## 命令

```bash
source tooling/env.sh
bash tooling/emulator-lab.sh sync-config          # 同步 config.ini 默认资源
bash tooling/emulator-lab.sh start [snapshot]     # 前台 exec 启动；无参数冷启动，有参数从快照加载
bash tooling/emulator-lab.sh wait                 # 等 boot + adb root + Magisk su 验证
bash tooling/emulator-lab.sh probe                # 跑 tooling/lab/probe-capabilities.sh
bash tooling/emulator-lab.sh snapshot save|list|delete <name>
bash tooling/emulator-lab.sh status|stop
```

`start` 用 `exec` 前台运行 emulator，输出重定向 `~/dev/avd/lab-state/emulator.log`，由调用会话持有；不用 nohup。启动前有内存守卫：WSL `MemAvailable` 低于「生效内存 + 512MB」时拒绝启动，不挤占用户进程。

## 资源事实（2026-11-03 实测）

| 项 | 值 |
|---|---|
| 平台最低 RAM | 2560MB。emulator 37.2.13 对 API36 镜像强制：低于此值日志报 `Increasing RAM size to 2560MB` 并按 2560 启动；1536MB 请求无效。脚本默认与 config.ini 均按 2560 落地 |
| CPU / 显示 | 2 核、720x1280 240dpi（`-dpi-device` 已废弃但仍传）、headless（`-no-window -no-audio -no-boot-anim -gpu swiftshader`） |
| guest 实际 | MemTotal 2472MB（2560 扣内核保留），稳定运行；boot 后 guest MemAvailable ~1.3GB |
| 宿主单台开销 | qemu RSS ~3.1GB；WSL（48GB 上限）boot 后 used 13.3GB / free 19.7GB，同机另有兄弟 SukiSU guest 时仍余 15GB |
| 4 台并发预算 | 每台按「guest 2560 + 宿主开销 ~1GB ≈ 3.5GB」计，4 台 ≈ 14GB，远低于可用；启动前仍逐台过内存守卫 |
| 冷启动 / 快照恢复 | 冷启动 boot 26.8s；从快照 `lab-lowres` 恢复到 ADB 就绪 13s |

## 版本

- Android emulator 37.2.13.0（build 16740729）、platform-tools（adb 1.0.41 / 37.0.1-15733141）
- 镜像 system-images;android-36;default;x86_64（Android 16），KVM 可用
- Magisk 31.1（`/debug_ramdisk/su`，31.1:MAGISKSU），SELinux Enforcing，su 上下文 `u:r:magisk:s0`
- 助手编译：NDK 28.2.13676358，`x86_64-linux-android35-clang -static`
- guest 内核精确版本未提取（kernel-ranchu 压缩）；`cgroup.kill` 存在证明 ≥ 5.14

## 能力探针结果（2026-11-03，冷启动与快照恢复各跑一次，均通过）

脚本 `tooling/lab/probe-capabilities.sh`，设备端两阶段（父阶段 unshare -m 重入自身 `in-ns`），`set -eu`，前置失败立即退出。

| 事实 | 结果 |
|---|---|
| Magisk su | `uid=0 … context=u:r:magisk:s0`，Enforcing |
| Magisk 安装布局 | `/data/adb/magisk/` 只有 magisk、magisk.db、modules、post-fs-data.d、service.d；**没有独立 busybox**，rprivate 不能依赖 Magisk busybox |
| rprivate 实现 | NDK 静态助手 `/data/local/tmp/dsh-su-lab-make-rprivate`（只调 `mount("/", "/", NULL, MS_REC\|MS_PRIVATE, NULL)`）；toybox `-o rprivate /` 不可靠（见 incident-root-cause），禁止 |
| 递归 private | mountinfo 字段级校验：第 7 列到 `-` 无 `shared:`/`master:`，0 违规 |
| cgroup2 | 挂载于 `/sys/fs/cgroup`（统一层级），uid0+magisk 上下文可在顶层直接 `mkdir` 建组，无需自挂实例 |
| cgroup.kill | 文件存在，唯一成员（探针自己的 sleep）写入 `cgroup.procs` 后 `echo 1 > cgroup.kill` 1 秒内死亡；组内若出现非预期成员立即退出不杀 |
| 最小 /dev | SELinux Enforcing 下私有 tmpfs 上 `mknod` null/zero/random/urandom 直接成功，无需 bind |
| 挂载隔离 | namespace 内 2 个挂载（tmpfs /dev + bind /system 只读副本），运行期间全局 `/proc/1/mountinfo` 探针路径计数 0 |
| 清理 | namespace 退出即卸载全部挂载，退出后全局 mountinfo 复查 0 残留；目录仅 `rmdir`。首轮记录有误：第 1 次 04:15:57 实际 `cleanup=prefix-left`，只有第 2 次 04:17:04 为 `cleanup=clean`；该结论已按修正探针重验为准 |

## 探针验收修正（2026-11-03 04:2x）

原探针在 `set -e` 下存在放行缺陷：mountinfo 读取失败或空文件按 0 计数放行、`cgroup.kill` 缺失时用普通 kill 后标记跳过、清理 `rmdir` 失败被吞。现已修正：

- `tooling/lab/common.sh` 的 mountinfo 读取失败/空文件返回非零。
- `tooling/lab/probe-capabilities.sh`：`cgroup.kill` 缺失直接 `exit 37`；运行中与退出后的宿主 `mountinfo` 必须可读非空（exit 45/51）；清理 `rmdir` 失败 `exit 52/53`。
- 新增宿主侧负向用例 `tooling/lab/test-probe-capabilities.sh`（空/缺失 mountinfo、正常计数、缺失 kill、清理失败上报）。

原「两次 cleanup=clean」不成立。

**修正后探针已在 Magisk 31.1 / Enforcing 下完整通过（2026-11-03 04:50）**：

- `cleanup=clean`、`after-exit-leak=0`、`cgroup-kill=ok`、`propagation=recursive-private`
- SELinux Enforcing 与 Magisk context 现为探针 assertion（非 warning）
- mountinfo 空文件/缺失/畸形在 common.sh 和探针设备端均硬失败（exit 6/8/22/45/51）
- cgroup.kill 缺失直接 exit 37（CHILD 赋值在检查之前，无 uninit crash）
- prefix-left exit 54（非零）
- 清理 rmdir 失败 exit 52

15 项宿主负向用例 `tooling/lab/test-probe-capabilities.sh` 全部通过。

## 快照

- `lab-lowres`（2026-11-03 04:15 保存，2560MB/2 核配置）：加载验证通过，恢复后 Magisk su、Enforcing、探针能力与冷启动一致。
- `default_boot`：emulator emu kill graceful shutdown 自动保存；加载待后续验证。
- 快照与硬件配置绑定：改内存/核数后旧快照可能拒绝加载，先 `snapshot list` 对账。

## 运行约束（已固化为脚本行为）

1. ADB 一律 `-s emulator-5580`，先 `lab_owned_device` 校验（AVD 名 + ro.kernel.qemu=1）；非 emulator-N serial 直接拒绝。
2. 禁止对共享 SDK 镜像、兄弟 guest、物理设备、5037 ADB server 做写操作。
3. 探针不移动 adbd 或任何宿主进程进 cgroup；组内出现非预期成员立即失败。
4. 设备端清理只用 rmdir + namespace 生命周期，不用 rm -rf。

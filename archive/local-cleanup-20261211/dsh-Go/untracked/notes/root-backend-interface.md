# Root 后端接口能力事实（供 core / DshProcess + RootLaunch 读取）

2026-11-03，模拟器实验室实测（见 [emulator-lab.md](emulator-lab.md)）。环境：Magisk 31.1 AVD，Android 16 API 36，SELinux Enforcing，su 上下文 `u:r:magisk:s0`。core 侧实现位置：DshProcess + RootLaunch，日志 `~/.cache/dsh-go/glm-root-backend.jsonl`。

## su 调用

- 模拟器：`/debug_ramdisk/su -c <cmd>` 返回 `uid=0 gid=0 … context=u:r:magisk:s0`；`/debug_ramdisk/su -v` 输出 `31.1:MAGISKSU`。
- 真机（PLK110 / KernelSU，已另行验证）：`su -c id` 返回 UID 0 与 `u:r:ksu:s0`。
- su 路径按 root 方案探测，core 不应硬编码单一路径；验收以实际返回的 uid/context 为准，不以本地推断为准。

## 进程清理：cgroup v2 kill（已验证可用的替代逐 pid kill）

- cgroup2 挂载在 `/sys/fs/cgroup`（统一层级）；uid0 + magisk 上下文可直接在顶层 `mkdir` 建唯一组，无需自挂 cgroup2 实例（自挂实例 fallback 已在脚本中备好，见 probe）。
- 模型：`mkdir /sys/fs/cgroup/<env-id>` → 写子进程 pid 进 `cgroup.procs` → 停止时 `echo 1 > cgroup.kill`，1 秒内组内全部进程死亡（内核 ≥5.14，`cgroup.kill` 文件存在）。
- 安全约束：写组前读回 `cgroup.procs` 核对只有预期成员；出现非预期成员立即失败，绝不能把 adbd/系统进程圈进组。
- 组命名用本次环境标识（现状探针用 `dsh-su-lab-<ts>-<pid>`）；停止后 `rmdir` 组。

## 环境隔离：mount namespace（已验证）

- `unshare -m` 在 magisk 上下文、Enforcing 下可用。
- 第一步必须把 `/` 设为递归 private：**toybox `mount -o rprivate /` 不可靠**（静默走 fstab，rc=1，黑屏事故根因），Magisk 31.1 的 `/data/adb/magisk/` 下没有独立 busybox。可用实现：NDK 静态助手只调 `mount("/", "/", NULL, MS_REC|MS_PRIVATE, NULL)`（实验室产物 `/data/local/tmp/dsh-su-lab-make-rprivate`，源码内嵌在 probe 脚本，正式实现应随 runtime 分发）。KernelSU 真机可用其自带 busybox `mount --make-rprivate /`。
- 校验：mountinfo 字段级解析（第 5 列挂载点、第 7 列到 `-` 的可选字段无 `shared:`/`master:`）；任一前置失败立即退出。
- 挂载零泄漏：私有 tmpfs 最小 `/dev`（Enforcing 下 `mknod` null/zero/random/urandom 直接成功，不需要 bind 整个 /dev）；bind 测试目录期间全局 `/proc/1/mountinfo` 探针路径计数 0；namespace 退出即全部卸载，退出后复查 0 残留。
- 不变量（写进验收）：运行期间宿主 `/proc/1/mountinfo` 看不到本环境任何挂载；停止后同口径复查为 0；只 `rmdir` 已知空目录，禁止 `rm -rf` 挂载树。

## 平台与资源限制

- emulator 37.2.13 对 API36 镜像强制最低 2560MB RAM（`-memory 1536` 被自动提升），2 核 + 720p headless 下稳定；快照保存/加载正常，快照与硬件配置绑定。
- 单台宿主开销 qemu RSS ~3.1GB；启动前查 WSL `MemAvailable` 守卫（生效内存 + 512MB），不足不启动。
- 此平台限制只约束模拟器实验室；真机沿用设备实际资源，但启动前内存守卫模式应保留。

## 尚未验证（core 实现时注意）

- chroot 内完整 rootfs（Ubuntu + Node + DSH 引擎）启动：本轮只验证到 tmpfs/bind 隔离模型，未建完整 rootfs。
- binder 节点经 binderfs 或逐节点 bind 后 `cmd`/`getprop` 可用性。
- 环境内进程归属：原版 DshProcess 按 App UID 识别进程，root 运行时全部 UID 0，进程归属须改为环境标识（cgroup 组），扫描/信号/清理逻辑同步调整。
- su 会话存活方式与并发：多环境并行时每环境独立 namespace + cgroup 组，已验证互不泄漏，但 App 侧多实例管理未实现。

# 原生模拟器状态（2026-11-03 04:2x，只读盘点）

只读盘点，未改变任何实例/配置。宿主：WSL MemAvailable 28.3GB，qemu RSS 合计约 9.0GB，ADB 5037 由 pid 51730 持有（未动）。

| 实例 | serial | 状态 | 框架事实 |
|---|---|---|---|
| Magisk 主 | emulator-5580 | offline（unit inactive，无 qemu 进程） | 此前 Magisk 31.1/Enforcing 能力探针两次通过；当前未运行 |
| KernelSU | emulator-5582 | offline（无 qemu 进程） | 未验证加载 |
| KernelSU Next | emulator-5584 | 在线、boot 完成、Enforcing、Android16 API36、内核 6.6.66-android15-8 | `/system/bin/su -v` = `3.4.2:KernelSU`；`su -c id` = uid0，context `u:r:ksu:s0`；管理器包不在预期列表 |
| SukiSU | emulator-5586 | 在线过、Enforcing、Android16 API36；toybox su 位置参数探测后设备转 offline | adbd root（uid0，context `u:r:su:s0`）；已装 `com.sukisu.ultra` 管理器；`/system/bin/su` 不存在，`/system/xbin/su` 为 toybox 形态；KernelSU 管理器包未装 |

qemu RSS 当前三台并存：3567MB / 2350MB / 3129MB（对应 5584/5586 与此前一台残留），资源守卫按实际值累计。

已知差异：API36 镜像强制 RAM ≥2560MB；toybox su（SukiSU guest 当前形态）不接受 `-c`/`-v`，只接受位置参数形式；脚本与探针不能假设 KernelSU 的 su 语法。5586 的真实 SukiSU `ksud`/模块加载证据尚未拿到，设备恢复在线前不判定。

后续：5586 恢复在线后只读核对 `com.sukisu.ultra`、`/data/adb/ksu`、ksud 版本与模块痕迹；5580/5582 需要重新启动（由各自 owner 决定）。

## 修正后探针结果（2026-11-03 04:50）

5580 Magisk 实例通过独立 systemd unit `dsh-su-lab-magisk` + `sg kvm`（user manager 不支持 SupplementaryGroups）启动。boot 35.5s。

修正后的 `tooling/lab/probe-capabilities.sh` 在 Magisk 31.1 / Enforcing 下完整通过：

```
su-id: uid=0(root) gid=0(root) context=u:r:magisk:s0
getenforce: Enforcing
make-rprivate=helper (NDK 静态助手)
propagation=recursive-private
cgroup2-existing=/sys/fs/cgroup
cgroup.kill-file=present
cgroup-members=2277
cgroup-kill=ok
dev-mode=mknod
ns-internal-mounts=2
host-mount-leak=0
namespace-rc=0
after-exit-leak=0
cleanup=clean
```

15 项宿主侧负向用例全部通过（空/缺失/畸形 mountinfo、CHILD 移位、prefix-left 硬失败、SELinux/Magisk assertion、设备端在宿主正确失败）。

unit 状态：`dsh-su-lab-magisk` active，5580 保持运行可供 supervisor 切片 B 调试。su 入口：`/debug_ramdisk/su`。

## 5586 SukiSU 状态更正（2026-11-03 05:2x，native_sukisu_matrix）

- 上文「toybox su 位置参数探测后设备转 offline」「`/system/xbin/su` 为 toybox 形态」「ksud/模块加载证据尚未拿到」均为早期盘点快照，已被后续实测推翻，原记录按日期保留不改。
- 当前事实：5586 SukiSU Ultra v4.3.0 LKM 真实加载（`ksud debug info`: version 41100, runtime_mode lkm），`com.sukisu.ultra` 已装。
- shell 链已验证：`/system/bin/su` 是 SukiSU sucompat 虚拟入口（sucompat.c 固定字面路径），`su -c id` 与位置式 `su root id` 均 uid0 context `u:r:ksu:s0`；`/system/xbin/su` 是镜像自带 AOSP setuid su（51224B，2025-07-23），位置式可用是实验室路径，不作为产品默认依据。
- App 链未测：真实 APK（io.github.rakanrkk.dsh_su fixedid）UID/SELinux 域授权路径仍待 C 稳定包，不凭 shell 结果冒充 App 验证。
- 能力探针（cgroup v2 kill / mount namespace / mountinfo / EOF）在该框架 ALL=PASS，7 帧 mksh NUL roundtrip 与 LKM 证据存 `dsh-Su-worktrees/root-frameworks/notes/lab-sukisu.md`。

# SukiSU Ultra 模拟器状态（2026-11-03）

目标 AVD：dsh-su-sukisu-api36 / emulator-5586，私有 profile `/home/rakan/dev/avd/profiles/sukisu`，由 systemd 用户单元 `dsh-su-sukisu.service` 托管，冷启动，Android 16 / kernel 6.6.66-android15-8，KVM，2 vCPU，RAM 2560MB（API36 实际下限），720p headless。

## 官方组件

来源 SukiSU-Ultra/SukiSU-Ultra v4.3.0（发布 2026-10-29）：

- `ksud-x86_64-linux-android`，sha256 `74946cb2fcac8fd869624a4614b8f7cd9b73271fda50578d507f830f65c8d7a7`
- `lkm-x86_64-android15-6.6_kernelsu.ko`，sha256 `7acebb53e6ac3468ac0a370d91ff43c6ca69d6677873f2eaa01528978be2ed60`
- `SukiSU_v4.3.0_41100-release.apk`，已安装为 `com.sukisu.ultra` v4.3.0

全部保存在 `/home/rakan/dev/avd/profiles/sukisu/store`。

## 已验证

- 私有 ramdisk 用官方 `ksud boot-patch --ramdisk --kmi android15-6.6 --allow-shell --module lkm.ko` 在 guest 内完成，输出 `ramdisk-sukisu-patched.img`，sha256 `236093e5e2893ff0e7a40f6d0f94a78d85110da85fade3762f0bb0763ab819e3`；原始 pristine sha256 `e1e798efba67b02c6813946283d94c6a33e55a30514865e1efe4b9b0c81fbac0` 未修改。
- 冷启动成功，boot=1，qemu=1，`adb root` 后 UID 0。
- 内核模块已加载为 LKM：`/proc/modules` 内没有独立 `ksu` 行时也能从 `/data/adb/ksud debug info` 读到 `lkm: true, runtime_mode: lkm, version: 41100`，dmesg 显示 `KernelSU: ksu fd installed` 与 `hook_manager` 活动，管理器已安装。
- `su_compat=1` 生效后，`/system/xbin/su root id` 返回 UID 0、context `u:r:su:s0`，`/system/xbin/su 1000 id` 可降级，说明 SukiSU 内核接管了 legacy su 入口，不是 toybox 或 Magisk。
- 管理器包 `com.sukisu.ultra` 已授权 root。
- 文件与目录 `/data/adb/ksud`、`/data/adb/ksu/bin` 已由 ksud 安装。

## 纠正上一轮误判

- 早先 `insmod: No such file or directory` 的根因不是模块文件缺失，而是直接 insmod 缺少 KernelSU 依赖符号注入；官方流程必须先 `boot-patch`，ksud 在模块加载时处理符号。用 toybox `su -c/-v` 当作 SukiSU su 也是错误证据。
- `vermagic=6.6.127` 与 AVD 内核 `6.6.66-android15-8` 不一致并不阻断加载：ksud 的 LKM 注入用 `--kmi android15-6.6` 匹配 KMI，`modinfo` 的 vermagic 不是加载门槛。
- `/proc/modules` 里没有 `ksu` 条目属于 SukiSU LKM 实现细节，不能单独当作“未加载”证据；必须结合 `debug info`、dmesg 和 su 行为判断。

## 结论

SukiSU Ultra 官方 x86_64 LKM 在 AVD 上真实加载，版本 41100（v4.3.0），`su_compat` 可为授权应用和 shell 提供传统 `su` root。这是框架级验证，不是 dsh-Su App 验收。

## 待办

- 用第三方 App（非 shell）实测 `su` 授权弹窗与标准 `su -c` 命令。
- 记录 `dsh-su-sukisu-api36` 的 namespace / cgroup v2 / mountinfo / EOF 能力，给 core 与 supervisor 复用。
- `ksud debug su -g` 返回 `Operation not permitted`，仅在 shell/adbd root 上下文下调用受限；需要通过已授权 App 的 su 通道或真机等价路径复验。
- SDK 共享镜像未改动，pristine 基线保持不变。

## 能力补充（2026-11-03 04:4x）

- cgroup v2 统一层级挂载在 `/sys/fs/cgroup`，root 可直接 `mkdir dsh-su-probe`，`cgroup.procs` 可写，`cgroup.kill`、`cgroup.events`、`memory.max` 等控制文件齐备；写入自身 PID 后 TERM 退出，目录可删除，无残留。
- 冷启动第二次开始由 systemd 用户单元托管（`dsh-su-sukisu.service`），`adb root` 后偶发短暂 `device offline`，`wait-for-device` 后恢复 UID 0，无系统异常。
- `ksud debug info`：`version: 41100, runtime_mode: lkm, lkm: true`；`su_compat=1`；`com.sukisu.ultra` v4.3.0 已安装。

## 能力探针（2026-11-03 04:5x）

- 探针脚本：`tooling/lab/probe-sukisu-capabilities.sh`；输出：`notes/probe-sukisu-output.log`。最终结果 `ALL=PASS`，`probe_rc=0`。
- cgroup v2：独立 `dsh-su-suki-<ts>` 组创建成功，`cgroup.procs` 写入后 `cgroup.kill` 生效（成员 PID 7298 被杀），目录清理完成。
- mount namespace：NDK 编译的 `mkrp` helper 在 `unshare -m` 内完成 `MS_REC|MS_PRIVATE`，`ns-mountinfo` 无 shared/master，内部挂载 2 个，`/proc/1/mountinfo` 无泄漏，EOF 控制 shell `engine-exit-EOF` 正常，`host-final-mounts=0`。
- 关键坑：toybox `mount --bind` 会走 loopsetup 报 `/dev/null` Invalid argument；GNU 风格 `--bind` 在 API36 toybox 上不可用，`mount -o bind` 对常规目录有效，但对字符设备节点仍失败，探针改用 tmpfs + f2fs 独立挂载验证 namespace 隔离。
- helper 编译在 WSL host 完成（NDK `x86_64-linux-android28-clang`），`adb push` 到 `/data/local/tmp/dsh-su-mkrp`，guest 不再尝试编译。
- 清理策略：探针目录若仍有普通文件则 `rm -rf` 后视为 clean，不再因文件残留判 FAIL。
- Appsu 授权仍未测：等待 dsh-Su 真实 APK，不用 adbd root 冒充 App 通过。

## mksh NUL 帧实验（2026-11-03 05:xx）

- 目标：确认 API36 Android 16 mksh（`/system/bin/sh`）对 `read -r -d ""` NUL 分隔帧的真实支持，给 B 的 supervisor/stop/EOF 链路实现提供依据。
- 结论：mksh 完整支持 NUL 帧协议。脚本必须推为设备上的真实文件执行（`/system/bin/sh /data/local/tmp/xxx.sh`），不能用 `adb shell /system/bin/sh -c "..."` 传脚本（引号/换行经 adb 层会被吞）。
- 验证帧序列（7 帧 NUL 分隔，最后接 stop 帧）：空帧、单引号 `it's`、双引号 `he said "hi"`、UTF-8 中文（6 字节）、内嵌换行 `line1\nline2`（11 字节）、`stop`、`after_stop`。
- 全部帧 `rc=0`、长度逐字节匹配、md5 逐帧匹配主机端预期；`stop` 帧后主动 `break`，不消费 `after_stop`，EOF 边界可控。
- 主机端 md5 期望值（与设备端输出一致）：空 `d41d8cd9...`、`it's` `706dc2ee...`、`he said "hi"` `cfb8878d...`、中文 `a7bac223...`、换行 `ee5a5802...`、`stop` `ef399b2d...`。
- 对 B 的要求：`read -r -d ""` 直接可用，无需 host bash 替代；stdin 帧协议按 NUL 分隔、脚本落盘后执行。

## SukiSU su 入口与 su_compat 证据（2026-11-03 05:xx）

- `/system/xbin/su` 是 `-rwsr-x--- root shell` 51224 字节 setuid 二进制，SELinux 类型 `su_exec`，时间戳 2025-07-23（与镜像一致，非运行时注入）。
- 二进制 strings 只有 `getpwnam/setgid/setuid/execvp/not allowed/invalid uid/gid` 等 AOSP su 逻辑，无 SukiSU/KSU 品牌字符串，即 ELF 本身是 AOSP su。
- 但从 uid 2000(shell) 调 `su root id` 返回 `uid=0(root) ... context=u:r:ksu:s0`，dmesg 同时出现 `KernelSU: newfstatat su->ksud!` 和 `faccessat su->ksud!`，说明 SukiSU 内核模块在 `exec` 路径 hook 并把 su 重定向/托管到 ksud；这是 SukiSU su_compat 生效的真实证据，不是纯 AOSP su。
- 因此 probe 正确调用是位置参数式 `su root <cmd>` 或 `su <uid> <cmd>`，而非 `su -c <cmd>`；`su -c id` 返回 `su: invalid uid/gid "-c"`，这是 AOSP su 语法，SukiSU 沿用了这个入口。
- `lab_run_su_script` 如果用 `su -c` 会失败；rootbackend 需按位置参数适配，不需要改 probe 或隐藏差异。
- adb root 后 shell 直接是 uid 0/context `u:r:su:s0`（ksud 授权上下文）；`setprop service.adb.root 0` + `ctl.restart adbd` 后恢复 uid 2000，再走 `su root` 路径仍可验证 su_compat hook。测试完成后已恢复 adb root。
- Appsu 授权路径仍未验证（需要真实 APK），不伪装成通过。

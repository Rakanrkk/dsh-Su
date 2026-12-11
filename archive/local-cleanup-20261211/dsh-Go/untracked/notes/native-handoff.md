# 原生任务交接状态

2026-11-03 05:0x，外部 opencode CLI 全部停写确认（WMI 0 进程，日志 mtime 均超 3 分钟无变化）。原生工具已验证可用。

## 分支与工作树

| 分支 | 工作树 | HEAD | 状态 |
|---|---|---|---|
| root-runtime | /home/rakan/projects/dsh-Go | 687357b | 集成分支 |
| feat/root-launch | /home/rakan/projects/dsh-Su-worktrees/root-launch | c600fff | RootLaunch 纯 JVM 12/12 通过 |
| feat/root-compat | /home/rakan/projects/dsh-Su-worktrees/root-compat | 744ce77 | 兼容组未提交，JVM 28/28 通过 |
| test/root-frameworks | /home/rakan/projects/dsh-Su-worktrees/root-frameworks | 744ce77 | 框架笔记与脚本，未提交 |

## 基础提交（root-runtime）

- 36620bc chore(repo): fork 仓库政策与 CI
- 744ce77 feat(build): root 构建入口与更新源配置
- 3163eed docs(readme): dsh-Su 项目身份
- 769212d l10n(brand): 界面文案统一 dsh-Su
- 687357b chore: 忽略 Kotlin 会话缓存

## 当前主线（用户优先 SukiSU）

- 5586 SukiSU Ultra v4.3.0 LKM 已真实加载，能力探针 ALL=PASS。
- A RootLaunch 纯 JVM 已 commit c600fff，12/12 PASS。
- B supervisor 旧 CLI 停写（235 行，仅 sh -n 草稿），交强执行者修帧/mock/设备。
- C DshProcess 集成旧 CLI 停写（编译通过但缺 double-onExit/frame 锁修复），交强执行者。
- compat 独立 28/28 PASS（default+root flag），正修 ROOT physical alias 防写入后提交。
- labprobe 15 负向 + Magisk 真实完整 PASS，5580 systemd active。
- Next 5584 su -v=3.4.2:KernelSU context ksu 已确认。
- KSU 5582 疑 AOSP su 重用，退回核验中。
- APatch KP 内核补丁成功但 Android 用户空间缺 initramfs，正在补 GSI。
- 物理手机全程禁止，主会话仅编排。

## 文件 Owner

| 文件 | Owner | 位置 |
|---|---|---|
| RootLaunch.kt / RootLaunchTest.kt | A 已提交 | feat/root-launch c600fff |
| supervisor.sh + mock + status | 新 B 强执行者 | feat/root-launch |
| DshProcessRoot.kt / Integration / DshProcess.kt / LaunchDiagnostics | 新 C 强执行者 | feat/root-launch |
| GuestSetup / PhoneStorage / RuntimeController / RuntimeInstaller / 测试 | compat | feat/root-compat |
| lab 框架脚本与 notes | framework | test/root-frameworks |
| emulator-lab.sh / common.sh / probe / notes | lab | 主区 |
| README / docs / l10n / .github / CONTRIBUTING | 已提交 | root-runtime |

## JVM 验证

| 组 | 数 | 结果 | flag |
|---|---|---|---|
| RootLaunchTest | 12 | 全过 | arm64 |
| RuntimeMountGuardTest | 14 | 全过 | default + root |
| RuntimeResetMountGuardTest | 6 | 全过 | default + root |
| GuestAgentsModeTest | 8 | 全过 | default + root |

## 模拟器

| 端口 | 框架 | 状态 |
|---|---|---|
| 5580 | Magisk 31.1 | systemd active |
| 5582 | KernelSU | offline / 核验中 |
| 5584 | KernelSU Next 3.4.2 | 在线 |
| 5586 | SukiSU Ultra 4.3.0 | 在线 / LKM 已加载 / 探针 ALL=PASS |
| 5588 | APatch | 预留 / 阻塞于 initramfs |

## 已知待修

- DshProcessRoot.kt / Integration：编译通过但缺 double-onExit/frame 锁修复
- supervisor.sh：newline-join 帧临时文件不支持多行参数，需真实 exec
- supervisor.sh：无 mock 测试，无设备运行
- SukiSU /system/xbin/su 是 toybox 形态，需 position args（2026-11-03 05:2x 更正：/system/xbin/su 实为 AOSP setuid su，SukiSU sucompat 虚拟入口是 /system/bin/su，支持 -c；shell 链已验证，App 链未测，见下方补充）
- APatch：initramfs 缺 /system，等待 alos-gsi

## SukiSU shell/App 链边界（2026-11-03 05:2x，native_sukisu_matrix 补充）

- shell 链已验证：v4.3.0 LKM 加载，`/system/bin/su`（sucompat 字面虚拟路径）`-c` 与位置式均 uid0 context `u:r:ksu:s0`；`/system/xbin/su` 是镜像 AOSP setuid su，位置成功只代表实验室路径，不进产品默认。
- App 链未测：真实 App UID（io.github.rakanrkk.dsh_su fixedid）ProcessBuilder + `/system/bin/su` command 模式等 C 稳定包与官方 manager 授权后进行，不借 adb root/run-as 域替代。
- 探针与 mksh NUL 帧证据：`dsh-Su-worktrees/root-frameworks/notes/lab-sukisu.md`（探针 ALL=PASS；`su -c` 在 xbin AOSP su 上 invalid uid/gid，不代表 sucompat 入口）。

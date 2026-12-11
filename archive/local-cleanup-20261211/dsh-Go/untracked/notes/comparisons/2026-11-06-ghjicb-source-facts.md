# ghjicb/dsh-Go 对照事实（2026-11-06）

本文件是本轮唯一新增事实笔记，供与 ghjicb/dsh-Go 源码对照。己方证据来自当前仓库 HEAD 与原始验收记录；对方事实由主会话独立核实，本会话未拉取其对象。

## 冻结基线与工作区边界

- 己方 root-runtime HEAD：`df198c8315cfcb284bccebdb9563c9d7b627f269`，与 origin/root-runtime 一致（git show-ref 实测）。
- 己方本地 main：`8fe1c1cd804ad763…`，origin/main：`03d8f697a59334e8b515a48cba5afc3e9848aad1`（git ls-remote 实测）。本地 main 有其他会话推进，本笔记不依赖其内容。
- 工作区存在已修改及未跟踪文件，含 RuntimeController/RuntimeInstaller/RuntimePlugin/runtime_bridge/permission_default_repair 及新增 RootProfileIo.kt。本轮只读，未改动这些文件。
- 本轮唯一写入：本文件。

## 公开 Release（己方，rakanrkk/dsh-Su）

- tag `v1.2.0-dev.1`，非 draft，prerelease=true。
- published_at：2026-11-06T01:09:01Z（北京时间 09:09）。
- 资产：`dsh-go-1.2.0-dev.1-arm64.apk` 205,069,295 B，SHA256 `1a0af64db77125fac0d42564055988800ac63131863bc570648888f0e4ae49c1`（与 outputs/1.2.0-dev.1/update.json 及 SHA256SUMS 一致）。
- Release body 明确验证环境：Android 14 ARM64 模拟器。
- 来源：https://github.com/rakanrkk/dsh-Su/releases/tag/v1.2.0-dev.1
- ROADMAP `docs/dsh-su-roadmap.md:13,82-83` 称已发布、同包验收通过 → 属实；ROOT_RUNTIME_PLAN `notes/ROOT_RUNTIME_PLAN.md:17` 的"尚未创建新版 GitHub Release"已过时（同文件 ：55 已写 dev.1 验收，两处自相矛盾）。

## 已验证能力（己方证据）

- Root runtime（libsu + runc）：
  - libsu 6.0.0 引入：app/android/app/build.gradle.kts:155-157。
  - Root shell 选择：runtime/RootShellSelector.kt:30-54。
  - runc 启动/停止：runtime/DshRuncClient.kt:22-31, 313-331, 437-464。
  - RootService uid=0 证据：notes/probes/root-normal-phone-mcp-20261106.json:70-75（RootService PID 30318 uid0）。
- 模型真实工具调用（1.2.0-dev.1 ARM64 模拟器同包）：
  - notes/probes/root-normal-chat-20261106.json:15-26：turn2 GLM-5.3-flash，bash id -u 返回 0，模型回复 ROOT_OK。
  - :90-93 会话持久化恢复。
- 手机控制 MCP（13 工具）：
  - 工具目录：phone/PhoneToolCatalog.kt:12-24（apps/open/intent/notify/clipboard/screen/collect/tap/type/scroll/key/tap_xy/handoff）。
  - x64 1.1.0+11060554 验证：root-normal-phone-mcp-20261106.json:24-68（screenMain/screenBackground/openBackground/keyBack 全 ok；handoff 超时）。
  - ARM 1.2.0-dev.1+11060753 验证：root-normal-chat-20261106.json:37-72（phoneMcp 13 工具、screenMain、keyHome、relaunch）。
- 升级保留数据：notes/probes/normal-root-upgrade-20261106.json（install-r、dataDir 保留、无 FATAL）；代码路径 RuntimeInstaller.kt:192-210（staging + home.carry）。

## Android 宿主任意 shell 工具入口：未发现

- 已检索 nsenter / host.shell / phone.shell / android.shell / shell tool / /system/bin 相关关键词（app、runtime、docs、notes 全域）。
- 结论：没有 `phone.shell`、`android shell`、`nsenter` 或等价的通用宿主任意 shell 工具入口。模型可调用的手机工具只有 PhoneToolCatalog.kt 定义的 13 项专用操作。
- Root 后端（RootStarter/RootShellSelector/RootService）只用于启动引擎容器和特权手机后端，不构成通用 shell 工具。
- Guest root bash 内访问 /system：
  - 代码：DshRuncClient.kt:284-293 按存在性将 /system、/apex、/linkerconfig rbind 到容器。
  - 文档：docs/design/root-runtime.md:109 "容器默认 PATH 不含 /system/bin；Root PTY 调用 Android 命令时使用绝对路径（如 /system/bin/cmd），或仅为该命令设置 PATH。手机操控仍由宿主侧 App 处理。"
  - 含义：guest root bash 可通过绝对路径调用 /system/bin 下的 Android 命令，但这是容器 bind 的读法，不是宿主任意 shell 工具。

## 与 ghjicb/dsh-Go 对照（对方事实由主会话与对方代理共同核实，已源码复核一致）

- 对方 main：`52891a22a149551e2353607cfc22fbdb1af62bd3`（git ls-remote https://github.com/ghjicb/dsh-Go.git main）。
- 对方相对上游共同基线 `18f6b6df`（2026-11-05T12:44:10Z）：13 个独有 commit、净 18 文件变更；落后最新上游 `8be2d028` 74 个 commit。
- 对方公开 Release：`v1.0.11`，published_at 2026-11-05T15:03:37Z，含 arm64 APK。来源：https://github.com/ghjicb/dsh-Go/releases/tag/v1.0.11
- 对方 18 文件 diff 中无 DshProcess / RootService / runc 变更。
- 对方 Root 工具实现（源码复核）：
  - PhoneCore.kt 约 :230 处 `su -c` 宿主命令执行入口；ShellGuard.full 直接 Allow，safe 模式按静态命令+路径规则检查。
  - 聊天 RootPill：safe 模式琥珀色、full 模式红色、original 模式隐藏。
  - shell_permissions_page：提供三档切换、分组命令列表、最近执行记录。
  - PhoneCore 记录命令前 120 字，ActionLog 存 300 条，UI 显示 100 条。
  - plugin_translate.dart：固定 DeepSeek API 机器翻译 + cache。
- 对方 README 当前写 scripts 整组锁死；"脚本每次确认"是旧源码注释，不属当前 README。
- 关键能力对照：
  - 宿主 shell 工具：对方有 Root shell 通用宿主任意命令入口（full/safe/original 三档）+ 权限 UI + 命令记录；己方未见等价通用宿主任意 shell 工具，只有 13 项专用 phone MCP 工具。
  - Root 引擎启动：对方独有改动不涉及 runc/RootService/DshProcess；己方已实现 libsu+runc 的 Root 引擎运行与生命周期管理。
  - 对方落后上游 74 commit；己方 root-runtime 分支活跃推进中。

## 未决条目

- ROOT_RUNTIME_PLAN.md:17 过时的"未发布"描述需其他会话更新（本会话不改该文件）。
- dirty 的 RootProfileIo.kt / permission_default_repair.dart 相关改动未 commit、未验收，属进行中实现。
- 旧 x64 包 handoff 验收超时；显式 OP_DESTROY 未覆盖；failed delivery 历史增补仍为计划。不能将未验证写成未实现。
- 实体手机（非模拟器）兼容未覆盖（notes/releases/1.2.0-dev.1.md:9 原文声明）。
- 宿主 shell 工具结论：未见独立的同等通用宿主 shell 工具入口；可用 guest Root bash 和 13 项专用 phone 工具。

# 开发入口

<!-- dsh-su-current-index:start -->
- [Git/Push目标防护记录](incidents/2026-11-06-git-push-target-guard.md)：gh未带--repo误指上游的事故事实、pre-push URL白名单与pushDefault/pushurl防护、限制与备份位置（2026-11-06）。
## 当前接续（2026-11-06，恢复会话）

- [持续开发实施计划](ROOT_RUNTIME_PLAN.md)：当前 goal active armed（接续已获用户授权；恢复前旧会话 goal 暂停属历史）；已批准双主线（Root 运行环境、后台手机执行）并行推进，M3 按实际需要支撑，维护走 1.2.x。
- 公开开发试用 1.2.0-dev.1（ARM64）已发布 GitHub prerelease：tag v1.2.0-dev.1（源码 ad5e279c）、APK 构建源 94600d1b、versionCode 11060753（发布更新记录口径，未二进制复核）；旧普通双ABI 1.1.0+11060554 及更早交付记录保留原号与历史区，规则见 ../docs/release.md。
- [公开产品计划与进度](../docs/dsh-su-roadmap.md)：只记录功能、版本和用户需要知道的限制；本批已按 D1 裁决同步中英里程碑状态（M3 按需支撑、双主线并行）。
- [普通release同包升级验证](probes/normal-root-upgrade-20261106.json)：两测试设备 install -r 到 11060554，dataDir 保留、pkgFlags 无 DEBUGGABLE、LauncherMist 前台加载，截图与未覆盖项见记录（历史探针记录）。
- 恢复门禁已通过：团队 dsh-su-flash-resume-20261106 四持久成员各以显式 Flash child 完成验证并同成员续响应，marker 为 FLASH_RUNTIME_CHILD_OK / FLASH_PHONE_CHILD_OK / FLASH_MEMBER_CHILD_OK / SOL_TO_FLASH_OK 及对应 SOL_*_CONTINUED（child ccee8e2e / eac6b5fb / e4a8c3f2 / f90d61b3）；旧团队 dsh-su-resume-20261106 留存不动。
- 旧会话 11 项业务任务已映射迁移到新团队任务列表；当前接续团队 t9（A1 修复契约）保持 failed 不洗白，独立处置与可推进契约见 t24（旧团队编号的 t9 另为 B2，两者不是同一任务）；A1c 事故窗口 dirty 影响未知与 workspace audit disposed 仍为未消除项。
- D1 路线裁决（t17）已完成：X1 七冲突裁定（运行期双门、真实组装断言、apt 待取证、cwd 不硬编码等）与首批切片实施契约；首批实施中（t26 Root LKG 原子 IO 与 writer 锁、t27 归档 UID/GID 保真、t30 后台目标身份与缓存原子安全），各自带独立 review，均未通过、不算验收。
- 双主线计划态：Root 线按 D1 裁决推进 LKG 原子 IO/writer 锁、归档 UID/GID 保真、Root 准备与安全模式失败可观测（apt 待取证不宣称可用，suenv overlay 为设计未实现）；后台线复用现有胶囊/通知/App 呈现与停止链，不新建 HUD 或执行循环，自动结束不暗切主屏。
- 恢复会话详情与旧新映射总表见 [FLASH_SESSION_RECOVERY-20261106.md](FLASH_SESSION_RECOVERY-20261106.md)。
- 用户要求持续推进直到明确喊停；单次候选交付后继续接续，复用已通过且输入未变的结果。Git/GitHub 已获用户明确授权（commit/push/PR 及合理使用不受限制；唯一 Git writer 为归档提交切片 t51，其余任务旧合同的禁写约定由 captain 具体新任务解除、不泛化，实际发布/部署另按具体确认与契约）。
<!-- dsh-su-current-index:end -->

<details>
<summary>历史记录（截至 2026-11-05，原文保留）</summary>

# 开发入口

- [Git 阶段管理状态](git-management-status.md)：分支收敛、远端推送、凭证解决方式与当前提交边界。
- [1.0.9-internal.4 Release 记录](release-preparation-1.0.9-internal.4.md)：发布目标、资产、验收范围与校验结果。
- [1.0.9-internal.4 Release 正文](release-body-1.0.9-internal.4.md)：内部候选的用户可见更新说明。
- [Worktree 状态](worktree-status.md)：当前工作区分支、HEAD、dirty、远端一致性与分支保留策略。
- [并行任务状态快照](agent-status.md)：当前协作会话状态、owner 边界与 04:10 历史事件快照。
- [Root 开发计划](ROOT_RUNTIME_PLAN.md)：目标、并行边界、依赖、验收和测试硬规则；产品路线唯一入口是根公开 [docs/dsh-su-roadmap.md](../docs/dsh-su-roadmap.md)。
- [黑屏事故根因](probes/incident-root-cause.md)：挂载泄漏与清理根因、已确认/高度可能区分和安全要求。
- [Root 后端接口契约](root-backend-interface.md)：dsh-Su 与 core 的接口依赖，已实现与待提供划分。
- [黑屏事故本地汇总](probes/incident-local-report.md)：设备侧执行与清理事实汇总。
- [原始事故快照](incidents/2026-11-03-black-screen/raw/)：脚本与报告哈希快照，不得重跑。
- [WSL 开发环境](local-development.md)：工具版本、加载方法与验证结果。
- [原版 arm64 runtime 底座](runtime-base.md)：官方 v1.0.9 来源、两层 hash、产物路径与构建输入漂移。
- Root 版本目标：保留原版功能和交互，仅调整本地环境启动与管理；以真实 root 运行 Ubuntu、DSH 和子进程，优先验证 chroot。
- 原版 `DshProcess.kt` 的进程识别和信号发送依赖 App UID；切换为 root 时必须同步处理进程归属、停止清理和文件属主。
- Root运行时已实现；internal.6有用户提供的历史真机实测，本轮新增改动开发中，当前状态见upstream-integration-runtime.md和ROOT_RUNTIME_PLAN.md。
- Root运行计划已同步上游 df4c9b2；App/内置 plugin 到 b109e16，真实 overlay 三核过，正确新包 1.1.0+11051721 在 root-m3-20261105，runtime 两 ABI 版本 x86_64=57f1cac7ec07、arm64=c7ee6898704f，上一错误包已隔离 rejected 目录，新包未装机/未发 Release；candidate69/70 分别用于 Dart 与 Native。
- [原生模拟器状态](native-emulator-status.md)：5580/5582 未运行，5584 KernelSU 3.4.2 root 可用，5586 在线装 SukiSU 管理器但 su 形态差异待核。
- [探针验收修正](emulator-lab.md)：原两次 cleanup=clean 结论不实；探针与 common 读取失败/缺失 cgroup.kill/清理失败现已硬失败，负向用例见 tooling/lab/test-probe-capabilities.sh。
</details>

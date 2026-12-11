# Flash Session 恢复与 dsh-Su 接续

记录日期：2026-11-06。此文件为私有工作交接，不用于公开发布。

## 当前决定与授权

用户已批准双主线与按明确切片自主推进，不必再次索要整体开工批准：

- 主线 A：完善 Root Ubuntu 安装、权限、包管理、恢复与实际工具能力；由原生能力提供简短环境说明，不能用提示词代替执行能力。
- 主线 B：Root 后台完成真实第三方 App 多步任务，不干扰用户主屏；复用原版 HUD 的操作简述、停止和用户接手；比较成熟框架后选择部件或薄适配，不另建 Agent loop、HUD 平台或常驻平台。
- M3 通用工作台下调为按需支撑项。持久负责人使用 `magpie/auto/gpt-6.1-sol`，独立研究、批量阅读、实现和测试尽可能并发委派 `magpie/auto/glm-5.3-flash`；用户明确 Flash 无限量，不因额度保守串行。Sol 负责拆分、路线判断、整合和独立验收，不重复 worker 大阅读。

当前 G0 门禁未通过，业务源码核对和开发尚未开始，路线文档尚未修改。原任务说明中早期“尚未批准”的措辞已被上述批准取代，但不扩大具体任务写范围：本批先只读取证、制定实施契约；路线文档仅 t10 可写；代码实现须由 captain 建立新的明确任务契约后推进。commit、push、tag、发布未授权，构建、装机和设备动作仍遵守各任务及后续契约。

## 位置、既有状态与安全边界

- 主会话工作目录：`C:/Users/Charm/Documents/ChatGPT/dsh-go`。
- 实际 Git 仓库入口：`C:/Users/Charm/Documents/ChatGPT/dsh-go/dsh-Go`，已核实为指向 WSL Ubuntu-24.04 的符号链接；真实仓库为 `/home/rakan/projects/dsh-Go`。
- 本文件 Windows 路径：`C:/Users/Charm/Documents/ChatGPT/dsh-go/dsh-Go/notes/FLASH_SESSION_RECOVERY-20261106.md`；WSL 路径：`/home/rakan/projects/dsh-Go/notes/FLASH_SESSION_RECOVERY-20261106.md`。
- 旧 team：`dsh-su-resume-20261106`；原 captain：`session-3ca71621-bb26-47aa-9a78-4d8ce6945c56`。团队查询和操作只用官方 `agent_teams_*`；历史只从本交接文件及 `session_search` / `session_event_read` 获取。禁止为恢复或修订计划直接检查、编辑 `.agent-teams` 状态文件、邮箱或 Session 事件。接续前必须阅读 [HANDOFF-20261106](HANDOFF-20261106.md)，保留其中 Root 环境安全约束。
- 已有 tracked dirty 和 private untracked 资料全部保留，不能清理、覆盖、暂存或当本批改动。原记录提到两项 tracked dirty，具体路径和当前 Git/版本事实由 t4 重新只读核实；不要把旧 INDEX、旧 active 或旧 APK 当当前 HEAD 已验证。研究基线记录为 `3e18664f`，未经 t4 核实不得当作最新 HEAD。
- 先读仓库 [AGENTS](../AGENTS.md)、[贡献契约](../CONTRIBUTING.md)、[架构](../docs/architecture.md)及现有 HANDOFF。保留小补丁集、上游共享流程、双语同步和唯一写 owner。
- 当前研究不调用 ADB。后续获准设备验证前先加载 `adb-service` skill，使用 WSL `/home/rakan/dev/android-sdk/platform-tools/adb` 与既有共享 5037；不启 Windows ADB server、不重启/kill 共享 server、不 kill 模拟器，不动用户启动的进程；保留既有 reverse、dummy provider 与其他会话连接/转发。诊断先查监听与使用者，不让诊断自动拉起服务。安装不卸载清数据；涉及设备、权限、用户数据和有副作用动作，按后续契约确认。
- 不读取凭据、真实聊天，不把 token/API key/机器隐私写入仓库或报告。本文件是私有资料，公开前另行排除。

## G0 失败与恢复结论

t6、t7 均为 **failed，不是 completed**。Sol 持久成员已可运行；显式模型查询和 `subagent(provider="magpie", model="auto/glm-5.3-flash", ...)` 的原样错误：

`Error: child LLM route "magpie/auto/glm-5.3-flash" is not allowed for this Session`

没有 Flash child ID、没有最终 marker，不得将工具存在或 started 当作成功。t6 期待 `FLASH_MEMBER_CHILD_OK`，t7 期待 `SOL_TO_FLASH_OK`。未尝试省略模型静默继承、替换模型或绕过 allowlist。

已安装 `@deepseek-ai/dsh-tool-subagent` 为 `0.2.2-rc.1`：Session policy 投影只接受首条 `subagent/model-selection-policy`，子代理继承父 policy，只有 fresh top-level 在创建时读取当前设置。设置服务只有初始化和私有 `current()`，没有更新既有 Session policy 的受支持 mutator。当前配置允许 Flash 不等于旧 Session 获得 Flash 权限。

源码依据：

- `C:/Users/Charm/.dsh/profiles/desktop/node_modules/@deepseek-ai/dsh-tool-subagent/lib/model-selection-settings.js:44-58`：首条 policy；同文件 `:83-103`：创建时继承/采样；同文件 `:104-117`：fresh top-level 偏好读取。
- `C:/Users/Charm/.dsh/profiles/desktop/node_modules/@deepseek-ai/dsh-tool-subagent/lib/types/model-selection-settings.d.ts:27-44`：无公开 mutator。
- `C:/Users/Charm/.dsh/profiles/desktop/node_modules/@deepseek-ai/dsh-tool-subagent/lib/index.js:89-95` 与同文件 `:172-205`：创建授权校验及模型发现，不是刷新入口。

现 team 来自 `@nanmicoder/dsh-agent-teams`。任意 fresh root 不能直接接管：

- `C:/Users/Charm/.dsh/profiles/desktop/node_modules/@nanmicoder/dsh-agent-teams/lib/lineage.js:105-144`：仅原 captain 或其 top-level fork 后代获 lead；普通无祖先 root 不匹配。
- `C:/Users/Charm/.dsh/profiles/desktop/node_modules/@nanmicoder/dsh-agent-teams/lib/tools.js:285-316` 与同文件 `:364-377`：fork 的成员操作仍经原 captain live anchor，仅 attach 原 Session，不改 `captainSessionId`，没有 ownership transfer 入口。

### t15 官方 CLI/API 最终核对

t15 已 completed，取代此前“尚在核对”的状态：没有查到可进入当前 Electron desktop 组合、创建 fresh root 并投递验证的现成官方 CLI 命令。`dsh --profile desktop --help` 实际退出 1：

`error: profile "desktop" is managed exclusively by the Electron application`

headless 可以按进程 cwd 创建 root 并用 `--session-id` 恢复，但禁用 GUI 保存凭据/auth consumer，且不 compose 已记录 agent preset，不能代替本桌面组合的路由验收。公开 Typert `session/create`、`session/selectModel`、`session/prompt` 存在，但当前 agent 未暴露对应创建/投递工具；不能虚构 REST、直连内部接口或另起服务替代。

fork 不是恢复新策略的方法：当前 Electron 归档的 `dsh-api-session-controller/lib/index.js:756-804` 传入 fork seed；`dsh-session/lib/types/fork.js:18-26` 用 `events.slice(0, boundary + 1)` 保留指定前缀，所以包含旧 policy 的 fork 仍保留它。归档根路径为 `C:/Users/Charm/AppData/Local/Programs/DeepSeek Harness/resources/app.asar/dsh/node_modules/@deepseek-ai/`；t15 用 Electron_RUN_AS_NODE 只读核实，普通文件工具不能直接穿 asar。

CLI 依据为 `C:/Users/Charm/AppData/Roaming/npm/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-headless/lib/startup.js:37-42`、同包 `lib/index.js:225-278` 与 `:333-341`、同包 `README.zh.md:56` 与 `:73-77`；公开类型见同层 `dsh-api-session-controller/lib/types/types.d.ts:264-287`、`:312-324`。CLI 与 Electron 不混作同一组合。

### 恢复顺序与交接验收

1. 用户在现有 Electron、同 workspace 新建普通顶层对话，选 `magpie/auto/gpt-6.1-sol`；不是 resume，不是 fork。提交文末首条消息。
2. 新 root 先显式查询并创建 `provider=magpie, model=auto/glm-5.3-flash` 的最小 marker 子代理，记录实际 child ID、请求/有效模型及最终回传。失败原样报告，不替换模型、不绕过策略，不启动业务。
3. 新 team 的持久 Sol 成员也必须各完成显式 Flash child 最终回传；至少重新建立 t6/t7 等价 G0 与同成员后续继续响应验证。宿主配置 `maxDepth=8` 已有证据；用户 team 深度 10 的有效值此前未核实。memberMaxDepth 是相对后代预算，host 是绝对创建深度，root 下成员即使相对预算 10 也至多再 7 层；不覆盖用户设置，不假称 10 已生效。
4. 用户已授权在官方工具允许的范围迁移任务。fresh root 没有原 team ownership；应通过支持的建队/任务操作建立新 team，并把下表及原始任务契约逐项映射，保留旧 ID→新 ID、owner、依赖、状态和失败证据。若缺少官方迁移或所有权接口，如实报告限制；使用本文件及 `session_search` / `session_event_read` 获取历史、核对映射，不直接检查 `.agent-teams` 文件，不手工状态导入。不得删除失败依赖伪装通过；新业务依赖对应的新 G0 成功，旧 t6/t7 仍记录失败。
5. 原 team、任务和邮箱留在原 captain；迁移完成、契约/状态映射与 G0 结果经交接验收前，不归档、不删除旧 team，不并行启动重复业务任务。恢复通过后按原批准持续推进；发布仍另问。

## 全部未完 t1–t13 快照

以下是已保存的 `agent_teams_status` 快照与任务契约交接；恢复时仅通过官方 `agent_teams_*` 查询，并用本文件及 `session_search` / `session_event_read` 核对历史，不直接读取 `.agent-teams` 状态文件；t1–t5、t8–t13 全部 pending、attempt 0；t6/t7 failed、attempt 1。业务任务的共同约束：只读取源码/原始证据，不写代码、配置或 Git，不构建/装机/设备操作，不运行真实业务模型。模型 G0 本身是获准的最小调用例外。t10 的四个文档是本批唯一业务文档写范围；本交接文件是 t16 单独授权，不扩展 t10。

| 旧 ID | Subject | Owner | Deps | 状态与允许写范围 |
|---|---|---|---|---|
| t1 | A1 Root Ubuntu安装、权限、包管理和恢复链最小修复契约 | runtime_worker | t6,t7 | pending；只读，无写路径 |
| t2 | B1 Root后台真实App操作链与不打扰不变量核对 | phone_worker | t6,t7 | pending；只读，无写路径 |
| t3 | A2 Root环境简述的原生系统提示注入设计 | runtime_worker | t1,t4 | pending；只读，无写路径 |
| t4 | V1 交付基线、可复用证据与双主线真实验收场景 | evidence_worker | t6,t7 | pending；只读，无写路径 |
| t5 | D1 决定双主线路线与逐切片实施契约 | continuity_lead | t12,t13,t8 | pending；只读，交实施契约，不改代码 |
| t6 | G0-V 实测持久成员到Flash子代理的完整回传与层级设置 | evidence_worker | 无 | failed；仅最小模型测试、非秘密配置只读，无写路径 |
| t7 | G0-S 实测Sol持久成员到Flash子代理与回传 | continuity_lead | 无 | failed；仅最小模型测试，无写路径 |
| t8 | C1 比较AutoGLM、Phase、Droidrun等的可复用执行部件 | continuity_lead | t6,t7 | pending；只读，无安装/设备/写路径 |
| t9 | B2 核实原版HUD操作简述、停止与用户接手的复用契约 | phone_worker | t2,t8,t4 | pending；只读，无写路径 |
| t10 | D2 更新中英文路线图及内部接续入口 | runtime_worker | t5 | pending；仅 docs/dsh-su-roadmap.md、docs/dsh-su-roadmap.en.md、notes/ROOT_RUNTIME_PLAN.md、notes/INDEX.md |
| t11 | D3 独立验收路线图、交叉结论及首批实施契约 | continuity_lead | t10,t12,t13 | pending；独立只读，无写路径 |
| t12 | X1 Root环境事实、原生提示与验证输入交叉审查 | evidence_worker | t1,t3,t4 | pending；只读，无写路径 |
| t13 | X2 后台任务、HUD与验收场景联合故障分析 | continuity_lead | t2,t9,t4 | pending；只读，无写路径 |

### 各任务不可丢失的内容契约

**t1 A1：** 拆 A1a RootIO/Root600、LKG package/deps/patch 读写与锁恢复；A1b rootfs uid/gid、服务账户、新装/升级 home carry；A1c apt/dpkg/mkdir EINVAL 的上游失败路径和成熟修法；A1d 终端/文件/命令、DNS/网络/存储与进程生命周期。每项交触发条件、源码行号、输入不变可复用测试、最小变更、唯一 owner/建议写路径、真实 verify 和最短真机验收。不得泛 chown 用户树/服务账户、chmod 放宽全系统、改 fullRoot 默认、用旧 chroot 脚本或旧 APK 冒充当前源码验收。SSH/服务/资源隔离只列依赖，不阻塞首个可用环境。

**t2 B1：** Root 冷准备→特权通道→trusted virtual display→App launch/task→树/截图→定向动作/中文文本/滚动→真实状态变化→释放。覆盖 singleTask/multiwindow 拒绝、已有前台同 App、外部 Activity、空树/Canvas/WebView、坐标与 display/frame、取消/锁屏/死亡/失效/释放。不能仅因 BackgroundDisplay 禁 TapXY 就直接放开；不支持时不暗切主屏、不伪成功。主屏用户继续另一 App 并操作时，分别测前台 Activity、焦点、触摸、键盘/IME、声音等，未覆盖不称全保证。交路径行号、能力/缺口、最小切片、owner/测试，和 HUD 划清共享文件。

**t3 A2：** 核实 DSH 0.2.2-rc.1 `systemPrompt.section/context/variables`、launch-environment、现有 dsh-su-tools、PhonePrompt/phone 工具、GuestSetup/RootLaunch/bridge 身份。比较现有插件/原生 runtime context/skill 或 AGENTS，优先原生最小接入，不建提示服务或平行模板。区分 Ubuntu/执行用户/ABI/映射/工具等稳定事实与 root/capability/前后台/网络动态事实及失效刷新；不凭 Root APK 硬编码权限，不声称 apt/后台万能。交中英简述、字段来源、只作用本地 Root runtime 的范围、子代理/重连/重启去重、稳定缓存前缀、真实 prompt 组装测试、owner/verify/回退及上游影响。

**t4 V1：** 以 HANDOFF、原 receipt 和代码核 HEAD/main/local origin、dev1 source/tag/code/asset 边界、tracked dirty/private 资料。核实际 native/Flutter/Node 工具、定向命令、增量 ARM 构建及输入未变已通过测试，避免全库矩阵和重复 hash。A 验收含 Root600 迁移/LKG/权限/apt/home carry/停止重启；B 含第三方 App 搜索、草稿填写、列表读取等完整任务，不交易不发消息，使用安全数据，主屏同时操作，观测焦点/IME/前台/display 回收与失败/取消/接手。不能用 demo Activity 代替真实 App；区分 OEM/真实 root/模拟器边界，只核已有设备证据，未来设备动作列出确认点。

**t5 D1：** 消费 X1、X2、C1，裁定共享事实与冲突，不只拼平行报告。每切片给 objective/inScope/outOfScope/acceptance、实际 verify、唯一 owner、依赖与组合加载验收。测试从仓库取证不猜路径。授权已覆盖明确后续开发切片；由 captain 建实施任务，不在本任务写代码/Git。中英路线图分已发布/当前源码/计划/真实验收，保留 dirty/private notes。

**t6/t7 G0：** 新环境下必须重做显式 Flash 创建和最终 marker，保留原失败。t6 同时核用户 team 深度与 host maxDepth 交集；t7 与后续同成员 t5 检查持久继续响应，不用省略模型的继承成功替代。

**t8 C1：** 固定 commit 核 Open-AutoGLM、Phase/Aether、Droidrun/Mobilerun 源码与许可；并发 Flash 分别核观察/树视觉、动作参数、中文输入、等待/完成、人工确认、取消/清理、display/frame 边界。分别判复用/薄适配/仅参考/不采用及理由。README 不当代码证据，前台控制不当后台隔离；同时交 B2/D1，不安装框架、不建第二套循环。

**t9 B2：** 核 `phone/a11y/OverlayCapsule.kt`、`OverlayBall.kt`、`ControlOverlay.kt`、`OverlayModel.kt`、`PhonePrompts.kt`、`PhoneTasks.kt` 与引擎调用方及固定上游。交操作短述从模型工具/任务状态到 overlay/notification 的全链；活动/停止/取消/完成/异常/重启/接手清理与晚到消息；非阻塞不抢焦点，不支持/需确认时说明，不能暗切主屏。复用原 HUD，列路径行号、缺口、建议写路径/测试/真实场景，划清 PhoneControl/PhoneTasks 唯一写归属。

**t10 D2：** 只在 D1 后修改表列四文件；保留 INDEX 既有 dirty 和历史，仅最小编辑过期当前块。公开中英同步双主线/HUD复用，区分 dev1/当前源码/计划/验收，框架参考不写已集成，公开稿不夹内部代理安排。内部入口同步任务依赖/验收/准确 Goal 状态，不复活旧 active；不动 App/生成物/版本/其他文档/AGENTS，不 Git 写/构建/发布；交实际 changedPaths、diff、双语/链接/版本检查。

**t11 D3：** 独立对照 D2/D1/X1/X2，验中英同义、能力分层、原生环境提示、Root Ubuntu、后台不打扰、HUD 复用、可运行切片与组合验收、无第二平台/无据容量限制、INDEX dirty 保留。交可建实施任务的契约及阻断，不再次索整体批准，不越任务写代码/设备/Git；Flash 可独立复核，Sol据原证据裁决。

**t12 X1：** 交叉审查 A1/A2/V1 接口，不重复研究；提示每项稳定/动态事实来源和失效行为，Root600/LKG/ownership 修复后的刷新、普通构建/远端隔离，环境变更→prompt→真实加载的组合断言与实际命令。独立路径并发 Flash，交冲突裁决、输入复用、缺口与 objective/inScope/acceptance/verify。

**t13 X2：** 消费 B1/B2/V1 专查联合失效：task/owner/display/frame、主屏焦点与 IME、超时/取消/错误/接手/死亡清理、跨 App 与不能后台 Activity。框架动作能力与隔离分开，不打扰断言有测量及失败判据；不转前台、不另建 loop/HUD。并发 Flash 核独立故障路径，交联合状态机、冲突及实施/组合验收切片。

## 可直接复制的新对话首条消息

> 请读取 `C:/Users/Charm/Documents/ChatGPT/dsh-go/dsh-Go/notes/FLASH_SESSION_RECOVERY-20261106.md`，继续 dsh-Su 双主线。你是同 workspace 的全新普通顶层对话，不是 fork/resume。先验证原生 subagent 显式 `provider=magpie`、`model=auto/glm-5.3-flash` 能实际创建并最终回传 marker；失败原样报告，不绕过策略、不替代模型、不开始业务。成功后按说明恢复持久 Sol 负责人及成员→Flash 回传门禁。我已授权在官方工具允许范围迁移旧 team 的未完任务，保留旧 team 直到交接验收；不要宣称新 root 能直接接管旧 team，不手改团队状态或 Session 事件。Flash 无限量，独立工作尽可能并发，Sol 负责判断与验收。G0/交接通过后按原批准持续推进明确切片，无须再次整体开工批准；代码另立任务契约，路线文档按 t10 唯一范围；已有 dirty/private 资料与共享 ADB/用户进程都保留。commit、push、tag、发布仍未授权。

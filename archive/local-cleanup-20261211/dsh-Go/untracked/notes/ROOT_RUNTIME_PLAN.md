# DSH SU 持续开发接续计划

<!-- dsh-su-current-plan:start -->
更新日期：2026-11-06。这里维护内部实施与接续；[公开产品路线](../docs/dsh-su-roadmap.md)只记录功能、版本、已知问题。

## 持续目标与停止条件

用户已明确要求“完整设定好计划，让主线挂 goal 模式”和“始终推进，直到我喊停”。恢复前旧会话的 goal 暂停属历史状态；当前根会话已获用户授权接续，goal bc31662c-5709-4192-8eb3-9919d800efe3 为 active armed，未设置 token_budget。GLM-5.3-flash 完全无限量，不浪费时可任意委派，无需顾及额度；允许任意并发和任意层级的子代理嵌套。

持续推进已批准的双主线（Root 运行环境、后台手机执行）与 1.2.x 维护；M3 自动化工作台只按实际需要支撑。可用切片交付后接续已有待办，候选包、文档或一次发版完成均不是整个目标的停点。只有用户明确叫停才主动暂停；真实外部阻断按 Goal 工具规则处理，并继续不依赖该阻断的任务。不得为保持运行制造无关功能、重复检查或空转轮询。

## 双主线计划态（2026-11-06，D1 裁决后）

- Root 运行环境线：计划推进 LKG 原子 IO 与跨进程 writer 锁、归档生产与提取的 UID/GID 元数据保真（含 mixed carry）、Root 准备与安全模式失败可观测（SafeMode/GuestSetup/RuntimeController 落点）。Ubuntu rootfs 持续环境保留既有所有权与升级数据保留链；包安装能力只作诊断与恢复契约，apt 可用性待取证、不作能力宣称；原生环境事实提示沿现有原生与插件路径设计（suenv overlay 为设计态、未实现，动态事实走 diagnostics 文件）。
- 后台手机执行线：任务状态、步骤短述、停止与用户显式接手复用现有胶囊、通知与 App 呈现及既有停止链，不新建 HUD 或执行循环；任务自动结束不暗切主屏，回主屏只在用户显式接手时由其裁决。

## 已有交付基线

- 最近交付：1.2.0-dev.1 ARM64 公开开发试用版；发布 tag v1.2.0-dev.1（对应源码 ad5e279c），APK 构建源 94600d1b，versionCode 11060753（发布更新记录口径，未做二进制复核），GitHub prerelease 已公开。旧普通双ABI 1.1.0+11060554 留在历史区。这轮真实模型聊天与后台操作另记，不把当前源码当作新交付包。
- 已入候选：任务中断观察、Root 后台按需提示、首个工具环境诊断插件，以及之前的品牌、权限、文件和运行时改进。
- 最近一次交付记录已确认正常构建、插件真实宿主加载和包内运行时一致性。没有相关输入变化时复用该结果。
- dev.1 已创建 GitHub prerelease 并公开发布；设备装机与后续 rc 收敛的真实状态按本轮记录确认，不把旧记录推成新验收。
- 完整 M1–M3 尚未完成。旧 11051253 与更早记录留在下方历史区，不作为本轮完成依据。

## 产品里程碑与剩余能力

| 里程碑 | 完成条件 | 已有能力 | 本轮要查清并接续的范围 |
| --- | --- | --- | --- |
| M1 开箱即用的 Root 产品 | 授予 Root 后核心功能可用；自动配置失败可解释、可重试；安装、使用、停止与重启可衔接 | Root 运行与权限准备、品牌、文件/终端和安装互斥已进入候选 | 核对仍影响实际使用的动作、生命周期和数据保留缺口；已有结果不重做 |
| M2 完整手机执行 | 系统直达、主屏、后台各按任务目标执行；返回真实结果，失败不跨屏误操作 | 主屏部分动作经 Root，后台已有执行基础及按需提示 | 补齐现有工具中有依据的 Root 动作与后台调用/反馈缺口，复用成熟后端 |
| M3 可长期使用与升级的自动化工作台 | 任务状态与引擎生命周期一致；插件可真实加载；更新保留用户数据；正常发布并持续跟随上游 | 中断观察、首个内置插件已入候选，既有升级与发布链可复用 | 核对升级/恢复剩余问题，选择有价值的插件增量，完成正常公开交付并接续维护 |

## 并行工作面（恢复前旧会话面，当前接续见 [INDEX](INDEX.md) 当前接续区）

工作面从事实核对滚动进入实施；已确认状态见下表，未确认项仍按核对中记录。候选路径不是同时授予多个代理写同一文件的许可。

| Owner | 当前任务与产物 | 核对路径 / 候选实现落点 | 完成条件与依赖 |
| --- | --- | --- | --- |
| phone_actions_gap | 列出既有手机工具到 Root/无障碍/宿主执行的覆盖；仅据真实缺口提出最小动作切片 | phone/PhoneCore.kt、PhoneContracts.kt、SystemActions.kt、a11y/RootMainActuator.kt、MainScreenDriver.kt、background/PrivilegedDisplayCore.kt | 已覆盖项明确排除；新切片有触发行为和现成复用接口；共享原生文件与后台工作面统一分配 |
| background_job_gap | 核对显式后台请求、Root 冷准备、取消与结束、失败反馈的完整调用链 | phone/PhoneControl.kt、background/BackgroundControl.kt、BackgroundDisplay.kt、ui/phone/dnd_mode_page.dart | 不重做已交付提示；只修影响实际任务的缺口，不改变 off/keep 意图，不静默切主屏 |
| upgrade_retention_gap | 核对升级、重置和失败恢复中用户数据保留的实现与现有证据 | runtime/RuntimeInstaller.kt、RuntimeController.kt、既有安装/更新策略模块 | 以具体失败场景决定切片；保留成熟 staging 与用户目录处理，不重写安装系统 |
| plugin_reuse_gap | 核对内置插件和上游已有能力，找出可以独立交付的下一项复用 | runtime/plugins/dsh-su-tools/、既有 plugin-kit/DSH 接口；装配变更单独交付 | 不新增平台；没有实际需求不扩功能；源码与装配接口先明确，真实加载结果按输入变化选择复用 |
| release_readiness_state | 给出现有候选正常发布的必要事项与实际缺口 | 既有 release_assets/build-root-apk/发布入口与当前交付资产 | 不重建已冻结且未变的输入；准确区分候选、公开发布、设备验证；发布动作交唯一 Git/发布 owner 执行 |
| rolling_git | 核对当前上游和工作树、接收切片、提交/推送与发版整合 | Git refs/index、接收目录、既有构建/发布流程 | 唯一 Git 写入者；保留他人改动，不改写共享历史；不以截图整理或临时清理阻塞产品 |
| device_availability_readonly | 确认是否有可用于最短真实调用的设备及现有授权条件 | 现有设备连接与已有证据入口，只读 | 遵循 adb-service；不自动安装、重启、改权限或点 UI；设备不可用只阻塞相应验证，其余开发继续 |

## 已确认切片（2026-11-06）

| Owner | 已确认状态 |
| --- | --- |
| plugin_reuse_gap | locale修复已合入开发线975b69d；限定 runtime/plugins/dsh-su-tools/lib/index.js 与 test/tools.test.js。 |
| upgrade_retention_gap | 普通与fakeRoot升级中断fixture定向验证完成并已合入24d03f9，既有生产保留链不重写。 |
| x64调试探针 | SDK36、code11060535，既有devprobe同签名覆盖安装保留数据，r16→r17；runc-mountns phase running、sessions读取/创建及PROBE OK。验证范围只限此调试包的Root运行与会话接口；没有provider key，未进行真实模型聊天。普通Release尚未替换这个probe，不写正式成品已验收。 |
| rolling_git | 上游已整合并推送，固定依赖验证通过。runtime owner处理DSH0.2.2-rc.1/r17与hostInstanceId补丁兼容；ready.hostInstanceId对当前Node/browser严格decoder需双格式兼容；只读审查已确认实际Web由/plugins读取client.browser.js，不需追加改Web静态dist。当前A兼容仅为整合过渡，最终按B，不作为新包发布方案。指南生成及CI Root job衔接静态核对已完成，Git统一接收。 |
| phone_actions_gap | 普通构建Root缺席回退修复已合入2a56916；随后MAIN Root swipe已编译和定向检查通过并合入7ccab9ac；Root触摸guard后续修复已commit/push（358589），设备实测未因此完成；依旧未进新候选，真实短调用/下一包另记，text不动。 |
| background_job_gap | 0.2.2也未记录failed delivery历史；成功receipt的deliveryHistory有messageId/lastDelivery/频控不变式，不能混入失败。拟在同一task存储增加可选failedAttempts(scheduledAt,attemptedAt)，沿已有存储/保留/队列机制，不动lastDelivery和重试；这是已分配的设计/开发切片，SDK/UI写入等新版基线整合，尚未完成。 M3下一个切片failed-schedule观察只是计划，未实现。 |
| guide_merge_resolve | c70源指南冲突按1.1.0解决、标题DSH SU，保留生成器机器版本标记；现guide_sync已生成并检查通过，源与生成README无冲突marker，待rolling_git统一接收；未手改生成物、未Git写。 |
| 依赖与覆盖安装 | 主线发现c70验证过程产生非上游的3个lock漂移，唯一Git owner只恢复该owner引入变动至merge-index，保留primary未知dirty；按--enforce-lockfile对应canonical输入做必要复验，不混用不同依赖的验证结论。主线已报告Cuttlefish覆盖安装11041954→11051721、UID/dataDir不变且正常launch未见该包FATAL；仅记覆盖安装/启动观察，不代表Root运行或聊天数据内容已验收。 普通双ABI包源9acd88899c025f439d57d0814146e2ff9e3e9b4e，实际1.1.0+11060554，非DEBUGGABLE、install-r、dataDir保留；x64当前UID10154缺之前numeric，不声明前后UID一致；ARM UID10110前后相同，正常会话主界面保留。受控Root启动/真实模型聊天另在主线owner执行，别从未点Start推断无Root权限或后台没启动。 |
| 版本约定 | 已公开发布的普通 ARM64 APK 为 1.2.0-dev.1，versionCode 11060753（发布更新记录口径），发布源码 ad5e279c、APK 构建源 94600d1b；更早的 11060657/2a346dd46acc 为内部候选，其产物与验收记录留在本表其余行，不作当前基线。pubspec 的 +1 仅为源码占位，不是 APK 的构建号；指南只标版本名。已交付旧包保留原号，规则见 ../docs/release.md。 |
| 首发优先级 | （本行为发布前写入的运行日志；其后 11060753 已随 v1.2.0-dev.1 公开发布。）用户新增优先级：先做出一个可用版本开始宣传，后续继续完善；已收到版号与并行路线。首发目标1.2.0-dev.1公开开发试用，只补核心使用阻挡，不等复杂后台/M3；公开路线M1 1.2dev1→rc→1.2正式、1.2.x修复，M2 1.3系统/主屏/后台完整执行，M3 1.4任务与插件；独立工作可提前并行，但不入本次冻结APK。同一dev.1包唯一真实model turn已发且失败：稳定码MISSING_CREDENTIAL，header.config为deepseek-official/deepseek-flash而非已配置GLM，无模型回复/Root工具结果；已确认是操作状态错位：GLM选择发生在另一空白会话；pendingModel只对下一次新会话生效，当前session.setModel可即时生效。失败turn仍是旧dev1/code11060657的MISSING_CREDENTIAL/deepseek-official，不是源码或网络bug，原失败turn不盲重放。主线在实际验收会话修正模型后验证；后续候选11060753由主线验收中。x64旧普通11060554 RootMCP MAIN/BG截图success、结束后display2释放、handoff超时未过，不能冒充新ARM包通过。公开4文档已同步默认main并推送bf76588e82c2。分享导出标题品牌修复94600d1已提交，属于真实APK输入变化；等选择问题原因明确，必要修复合批一次cached ARM，新内部code>11060657，版本名仍1.2.0-dev.1。旧2a APK不含title修复。SDK声明9abe不进APK、无需重建；最终release tag可含非APK文档修复，docs/guide等生成资源仍是APK输入。 |
| device_availability_readonly | 已完成只读可用性核对，本审查会话不占用设备；不把连接正常等同于新版设备验证。设备owner正在只读寻找release已有A11yProbe/MCP/status短调用入口，准备后续B包的Root/MAIN/BG/数据保留验证；MAIN/BG短调用仍是入口核对与准备，未报告通过。 |

原生文件路径前缀为 app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/；Flutter 文件前缀为 app/lib/。

## 接续与整合方式

1. 各核对任务完成即给出有依据的最小实现切片，或明确无须改动。主线立即择优分派，不让全部工作等一个长任务。
2. 已确认且互不干扰的功能充分并行使用 auto/glm-5.3-flash。每个实现任务明确写路径、交付物和依赖；共享文件只由一个 owner 修改，需要时用独立短分支/工作树隔离。
3. 同一 Git index、最终整合构建和同设备写操作保留必要串行。执行者完成后及时接下一个有价值的已授权待办，不固定两个或五个并发上限。
4. 按改动选择简单单元测试与静态检查，复用输入未变的通过结果；只对真实连接风险做必要短调用，不回到模拟器 UI 点击或全库矩阵。
5. 运行时与 APK 沿既有正常装配/构建链交付。实际运行时、清单和插件来自同批确定输入；不得只换清单或手改已构建 APK 冒充新包。沿用现有产物检查，不追加重复核验工程。
6. Git/GitHub 授权（2026-11-06 更新）：本轮恢复会话曾明确禁止 commit/push/tag/发布（含 git add 等一切 Git 写）——此为已过去的旧约束，仅作历史记录；用户其后明确授权「允许创建 commit、PR 等等 GitHub 的所有合理使用不受限制、充分使用」。当前允许 commit/push/PR 及 GitHub 合理使用，Git 写由唯一 writer（归档提交切片 t51）对明确已审切片执行；各实施任务旧合同中的禁 Git 约定仍只由 captain 具体新任务解除，不泛化为所有成员并发 index 写。提交保留已有 dirty/private、不夹带、不做全量 add；内容、技术测试通过、官方 revision 核实与手机产品验收继续分层，实际产品发布/部署按具体确认和契约执行，不凭本句自动执行。公开进度只写用户功能和版本状态，内部 owner、源码证据与执行记录留在这里。
7. 每轮写清“完成了什么、下一项是什么、哪项有具体阻断”，保持 Goal active 接续推进。临时清理被拒绝不转化为整个开发暂停，也不绕过拒绝。

## 进程身份兼容取舍（2026-11-06）

状态：0.2.2/r17完整B prefix中，内置SU工具真实宿主注册和执行、contributions面板与进程ID、view读取已验证；App consumer/provider fixture仍收尾，普通release其后已随 1.2.0-dev.1 形成并公开发布。接通后删除gateway/client vendor patch及pins，保持上游ready，不发布A新包。
建议选B：在现 /dsh-go/v1/contributions 增加可选进程稳定ID，保持上游 ready.host 原形状；接通后删除 gateway/client host-instance 补丁与对应 pins。A仅修随包客户端，外部未更新严格JS客户端仍拒绝新增host字段；C的$events没有现成可忽略能力参数，当前服务强制空args，另做协商比B多维护。
B保持小范围：进程内共享ID跨bridge重载不变、重启才变；ID进入contributions的ETag计算；Dart按client+MuxGeneration读取并缓存，不能用会在异常时返回previous的面板provider当新进程证据；缺接口/缺字段/读取失败按unknown处理，原job列表可用；迟到结果沿既有世代守卫丢弃。

<!-- dsh-su-current-plan:end -->

<details>
<summary>历史记录（截至 2026-11-05，原文保留）</summary>

# DSH SU Root 运行计划

本文件是当前唯一有效计划入口。早期纯 chroot 路线为历史归档，不再作为当前实施依据；此前撤回记录已被后续授权取代，当前范围以 M1–M3 验收项为准。

## 已确认产品里程碑

**M1 开箱即用 Root 原生 DSH SU**
只授 Root，系统权限自动配置；品牌/说明统一，聊天、终端、插件、文件及启停完整可用。完成条件：安装后无额外系统权限引导，引擎正常启停，核心对话功能通过 Root 运行。

**M2 完整手机执行**
Android 系统直达 + MAIN + BACKGROUND 共用现有工具入口按任务选路。默认主屏，明确不打扰才后台，后台失败不偷偷切主屏。Android 14+ 门槛与 capability 真实返回。完成条件：主屏/后台操控按选择正确执行，capability 状态与系统真实一致。

**M3 自动化工作台**
复用 schedule/job/会话，执行前准备、结束清理。job 进程内状态在重启后标 interrupted，不无缝恢复、不自动重放手机动作。更新走 staging 和 /root 保留、同身份签名更新源，正常发版/小补丁随上游。完成条件：定时任务重启后正确标注、更新路径同签名覆盖、发版流程跑通。

三个里程碑并行准备，不串行等待；每个里程碑内按可用切片交付，不攒巨型合并。

## 并行流

| 流 | 范围 |
|---|---|
| A 生命周期 | Root 启动/停止/重启、进程归属、挂载清理 |
| B 品牌 | DSH SU 文案/说明/身份统一 |
| C 自动授权 | ensureRootAccess 自检/预配/错误传播 |
| D 文件/终端环境 | Root 导出、selector guard、终端 attach |
| E 系统直达 | Android 系统命令 Binder/Bionic 入口 |
| F 主屏 | 默认操控路径、MAIN 驱动 |
| G 后台 | 不打扰模式、BACKGROUND 驱动、失败不回切 |
| H 任务衔接 | schedule/job/会话整合、interrupted 标注 |
| I 数据更新 | staging、签名更新源、/root 保留 |
| J 本地 Git/上游发布 | 分支管理、commit/push、发版/小补丁 |

各流的 owner、依赖、用户可见产物、完成条件和实际阻断由主会话按真实文件边界分派和维护，后续补 owner 即可，不新增管理系统或长矩阵。

## 验证规则

- 每个受影响单元做定向测试 + 静态检查；集中增量构建。
- 输入不变不重跑；不模拟器点 UI；不重复 hash。

## 当前进度（2026-11-05）

上游 `df4c9b26017d51ac00d47104fc1c5b0c587b1410` 已合入 `f9c33dd56e239e863ceba7fe579725b5ff4a9372`；可追踪源基线是 `b00fe23f1249fafed63637a8076ad71f02a69a74`。M1 已含 access（43c69a3）、runtime install gate（747540a）、Ubuntu runtime lock（9707e31）和 WSL script helper（c992648）四个提交。

M1/M2 已收尾到 `39860d892c39a7bdcea1167a323044418c1c04b4`：M2 主屏直控、Files 公开入口与测试边界、Dart analyze、两 prompt goldens、normal/Root native 定向测试均已通过。`6f8e2966eb9c1c67a9abd4981dc98c289e49326d` 修复 guide 中 8 处旧 UI 标签；`guide_sync.py` 26 files checked and built，`--check` 通过并已推送。正式包在 `outputs/root-native-20261105`，两 ABI 为 1.1.0+11051253 正式签名；实际 build 源是 `fb2b20054a6daf62231af181858320a586a05f41`，`39860d8` 仅增加两张 PNG。CI `41971014554` 在 guide 修复前的旧源上运行。candidate69 是 Dart 树，candidate70 是 Native 树；primary 的 M3 dirty 保留且未进交付包。

后续新增业务、技能和诊断面板优先复用现有 DSH/Cordis 插件与 `plugin-kit`；Root 授权、初始化、runc 和 Android 后端保持集中原生，先做 capability 检测，不全量迁移或新建平台。

### M3 host 实例身份切片

`runtime/patches/zzzzzzzzzz-host-instance-id.diff` 在 `TypertGatewayService` 构造时用 `crypto.randomUUID()` 生成实例 `hostInstanceId`，并加入 `$events.ready.host`；同一 gateway 实例的所有连接复用同一值，`clientId` 仍是每次连接生成，不能当重启身份。旧 host 缺字段时保持兼容。

`packages/dsh_client` 的 `HostReadyEvent` 和 `MuxGeneration` 增加可选 `hostInstanceId`，解析 `$events.ready.host.hostInstanceId`；缺失时为 null，不从 `clientId`、mux generation 或缺失 job 推导重启。

定向验证：隔离 staging 复制全部 pins 涉及文件后，`rtbuild.py patch-dsh --dsh-version 0.2.1-rc.4` 对新 patch 记录 `before=4fbe460f…`、`after=0e175560…`，fresh staging 应用同一 hash；真实 `dsh web` 两条 WebSocket `$events` 连接分别获得不同 `clientId`，但相同 `hostInstanceId=1e07a29f…`。`dart analyze` 和 `dart test test/models_test.dart --plain-name "ready hostInstanceId is optional"` 通过。后续 App interrupted 接入仍需：在 `jobsProvider` 层保存上次 ready 的 hostInstanceId，只有新实例身份与上次不同时把先前 live job 映射为 interrupted；缺失字段不能触发映射。

第二次 fresh host 实测：同一 staging 正常停止后重启，两次 ready 分别为 `hostInstanceId=22723c73…` 和 `2e4e682e…`，`different=true`；`clientId` 也不同。临时 staging、临时 host 进程和 38202 监听已清理。

M3 App 与内置 plugin 源码已提交到 b109e1654ce69886d412560487a99ae3a763f306 并推送；工具 host 三核注册/调用已在后段记录。App 定向：job_watch_state 观察模型保存上次 ready 的 hostInstanceId，新实例身份才把先前 live job 标 interrupted，旧 generation 取消带 guard；UI interrupted 展示无 RPC 依赖，live job 仍可 follow/kill。BG 按需 Root 在冷启动未连接时也显示；BG 13 case、M3 state 相关 case、UI 1 case、analyze 和 l10n 检查均通过。

Native files 公开入口已修复并提交。装配脚本已提交到 ea640d068249c9c74ec81618b97287a25efaa49c 并推送；runtime ROOT_RUNTIME=1 x86_64=57f1cac7ec07、arm64=c7ee6898704f，两 manifest 均含 plugin 0.1.0；实 DSH 三核注册/调用已通过。正确新包 1.1.0+11051721 在 outputs/root-m3-20261105；上一错误四文件已隔离到 outputs/rejected-root-m3-20261105。新包未装机、未发 GitHub Release、无新全 CI。产品路线以根公开 docs/dsh-su-roadmap.md 为唯一入口。


M1/M2 已交付并推送；11051253 本地包边界保留。M3 当前状态：host 实例身份切片已提交；App interrupted 观察模型与 features_state 接入已提交；UI/l10n/SDK 字段切片已随 App commit 交付。正确新包 1.1.0+11051721 已完成验收；旧 1.1.0+11051253 包目录保留。

Suki 5588 旧数据 working 副本 metadata/runtime 可读，已停机保留；业务会话级数据未验证，不阻开发。

## 历史归档

早期纯 chroot 路线（su + Ubuntu rootfs + chroot + mount namespace）在 2026-11-03 真机黑屏事故后已有 libsu + 官方 runc 最终路线取代。事故根因和安全要求见 [probes/incident-root-cause.md](probes/incident-root-cause.md)；原始脚本和报告快照在 `incidents/2026-11-03-black-screen/raw/`，不得重跑。旧挂载测试硬规则仍适用于任何涉及 mount namespace 的实验。
</details>

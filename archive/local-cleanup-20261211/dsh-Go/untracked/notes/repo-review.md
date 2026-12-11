# 仓库管理初始化审阅（只读）

范围：`.github/` 新增 ci.yml / upstream-sync.yml / PR 与 Issue 模板，上游 pr-gate 与 allowlist 删除后的遗留，fork 正确性，生产部署/发布/自动 merge 风险，token 权限适配，入口链接，root 稳定性表述。未做 GitHub 写操作，未 commit/push，未读凭据。

## 结论

初始化整体正确：pr-gate 与 allowlist 已删净，workflow 权限最小、无生产部署/发布/自动 merge，fork 守卫与 remote 一致，actionlint 通过。3 个待处理问题：AGENTS.md 仍保留上游「禁止外部 PR」政策并与 CONTRIBUTING 冲突（含对已删 workflow 的死引用）；README 仓库身份与 Issues 入口两处指向错误（Argon 范围）；upstream-sync 同日重跑有一个边缘失败路径。

## 问题

### 1. AGENTS.md 外部 PR 禁令与 fork 政策冲突，引用已删除的 workflow

- `AGENTS.md:37-43`「不接受外部 PR（最高优先级）」整节与 `CONTRIBUTING.md:7` / `CONTRIBUTING.en.md:7`（"本仓库接受外部 PR"）直接矛盾。
- `AGENTS.md:42` 引用 `.github/workflows/pr-gate.yml`，该文件已删除（`.github/workflows/` 现仅 ci.yml、upstream-sync.yml），属死引用。
- 同一政策残留：`.agents/skills/pr/SKILL.md:6`「外部 PR 一律不接受」；`.agents/skills/review/SKILL.md:56`「本仓库目前不接受外部 PR」。`.agents/skills/review/references/verification-map.md:31` 为条件式表述（"若未来重新接受"），恰好适用现状，不需改。
- 影响：按 AGENTS 执行的 agent/会话会拒绝或关闭外部 PR，与仓库实际政策和 CI 行为相反。
- 最小建议（本次未改）：AGENTS 该节改写为 fork 政策——接受外部 PR、上游改动经 `chore/upstream-sync-*` PR 人工审阅合入、不自动 merge/发布；删 pr-gate 引用；同步修改两句 skill 文案。

### 2. README 仓库身份与 Issues 入口指向错误（Argon 范围，仅报告）

- `README.md:27` / `README.en.md:27`：「本仓库是 dsh-Su（Rakanrkk/dsh-Su）」。实际 git origin 为 `https://github.com/Rakanrkk/dsh-Go.git`（remote -v 查证），与 `CONTRIBUTING.md:7`、upstream-sync.yml:22 守卫一致。仓库身份表述矛盾。
- `README.md:324` / `README.en.md:324`：Issues 链接指向上游 `https://github.com/ccch1mneyyy/dsh-go/issues`；`CONTRIBUTING.md:10` / `CONTRIBUTING.en.md:10` 指向 fork `Rakanrkk/dsh-Go/issues/new/choose`。触发：读者按 README 提 issue 会进上游。
- 最小建议：核实定位后统一仓库身份表述；Issues 链接改为 fork 地址。

### 3. upstream-sync 同日重跑会以失败告终（边缘）

- `.github/workflows/upstream-sync.yml:79-108`：同一天二次运行（当日已开 sync PR 且未合并时手动 dispatch）时，`git checkout -B` + push 更新同名分支成功，但 `gh pr create`（:104-108）因该分支已有 PR 报错退出，run 变红；PR 本身正常。
- 最小建议：`gh pr create ... || gh pr view "$BRANCH" --json url`，或建 PR 前先查既有 PR。

## 逐项核查结果（通过项）

- **pr-gate / allowlist 删除**：全文 grep `pr-gate` 仅命中 AGENTS.md:42（见问题 1）；无 `*pr-gate*` / `*allowlist*` 文件残留；其余 "allowlist" 命中均为业务概念（dsh_remote 中继端点白名单 `tunnel_carrier.dart:19`、`carrier.dart:51`、插件 allowlist 等），与 GitHub 政策无关，不属遗留。
- **workflow 集合**：根 `.github/workflows/` 仅 ci.yml、upstream-sync.yml；无 release / deploy / Pages 工作流。`market/.github/workflows/`（check/watch/publish，含 auto-merge 与发布逻辑）是 dsh-go-market 仓库的源码副本——GitHub 只读仓库根 `.github`，它们在本仓库不会运行，无生产部署风险。
- **ci.yml**：`permissions: contents: read`（:22-23）；触发 pull_request / push(main) / dispatch（:12-16）；改动面选择（:75-79）与 CONTRIBUTING「常用检查」、PR 模板七项清单、AGENTS 命令一致；l10n check 在 flutter-app 面（:121-122），`app/tool/l10n_merge.py` 改动经 `^app/` 规则联动；未 pin Flutter stable 为注释声明过的已知取舍（:9）。
- **upstream-sync.yml**：job 级守卫 `github.repository == 'Rakanrkk/dsh-Go'`（:22）与 git remote origin 一致（`remote -v` 查证）；`contents: write` + `pull-requests: write`（:12-14）为 push 分支和开 PR 的最小权限；只用默认 GITHUB_TOKEN（:4 注释、:86），无 secrets；冲突路径 `git merge --abort`、不 push、写 step summary 后 exit 1（:59-77）；无自动 merge、无 release、无部署。cron 周一 03:17 UTC（:9）。
- **依赖版本存在性**：actions/checkout@v7（最新 v7.0.1，2026-07-20 发布，GitHub API 查证）、actions/setup-node@v4、subosito/flutter-action@v2 均存在。
- **模板**：PULL_REQUEST_TEMPLATE.md 检查清单与 ci.yml 五个 job 一一对应，无过期命令；bug.yml / feature.yml 无仓库链接；config.yml contact 链接指向 `Rakanrkk/dsh-Go#readme`（:4），正确。
- **符号链接**：`CLAUDE.md -> AGENTS.md`（wsl readlink 确认）。Windows UNC 下读取 CLAUDE.md 失败是 WSL 共享对符号链接的限制，非仓库问题。
- **入口链接目标存在性**：LICENSE、ASSETS.md、THIRD_PARTY_NOTICES.md、SECURITY.md(.en)、CONTRIBUTING.md(.en)、docs/dsh-su.md、docs/guide/README.md 及 {zh,en}/01–12 全部存在。除问题 2 外无失效入口。
- **root 未写成已稳定**：docs/dsh-su.md 状态表如诚实：整体环境「开发中」（:23）、chroot 集成中（:48）、Root 引擎后端与生命周期「开发中」（:57），仅构建隔离与 chroot 基础验证标「已完成/已验证」；README.md:212 明确默认 PRoot 兼容启动；changelog 中 root 相关功能均注明未真机验证（changelog.md:11）。未发现过度声明。
- **token 范围**：两 workflow 仅用 `github.token`，仓库文件无 secrets 引用；未读取任何凭据。

## 验证方法

- actionlint v1.7.12 官方 release tarball（sha256 与 release API digest `8aca8db9…` 一致）跑根目录两个 workflow：退出码 0，无告警；临时二进制已删除。WSL 内 raw.githubusercontent 直连失败一次，改从 github.com release 直接下载成功。
- 全文 grep：`pr-gate`、`allowlist`、`外部 PR`、`auto-merge|gh pr merge`；glob 文件名残留；`git remote -v` 与 `git log -5`；webfetch GitHub API 查 action 版本存在性。
- 未运行测试套件与构建（本审阅无需），未使用 ADB/模拟器。

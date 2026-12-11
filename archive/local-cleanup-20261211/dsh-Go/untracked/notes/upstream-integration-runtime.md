
## 2026-11-05 上游同步收口

- Dart 合并冲突后必须先跑受影响文件的定向 `flutter analyze`，再提交；本轮在 CI 才发现未用 fixture 与重复 import，已在 `8228f00` 修正。
- `runtime/patches/pins.json` 新增补丁触到已有 fork patch 的同一 DSH 文件时，必须核对 glob 排序后的完整串行链。本轮 `workspace-files-final-symlink.diff` 先于上游 `zzzzzzz-workspace-observation-queue.diff`，两者都从原始 hash `1d633aaf…` 开始，导致 `broken patch hash chain`。
- 处理方式：保持上游 queue patch 原样，把 fork patch 重命名为 `zzzzzzzz-workspace-files-final-symlink.diff` 放在其后；用 `rtbuild.py` 的严格 hunk 应用器重新计算 queue 后 hash `1cdd038c…` 和最终 hash `e810b7ee…`，再用 canonical `patch-dsh` 全链校验。
- PowerShell 向 WSL bash 传多行命令时必须用 LF 规范化的临时脚本或 `wsl --cd` 单行；CRLF 会让 Java 参数变成 `--version\r`，导致构建环境探测假失败。
- 新上游同步冻结前至少检查入口：受影响 Dart 文件定向 analyze；同文件新增 patch 用 `python3 -I runtime/lib/rtbuild.py patch-dsh --prefix <fresh npm prefix> --dsh-version 0.2.1-rc.4` 全链验证；CI 合并 commit 的 tree 必须与本地 HEAD tree 比较，不能只看 commit hash。

## 2026-11-05 issue/PR 清理与当前范围

- 用户授权删除 GitHub issue 和 PR：Rakanrkk/dsh-Su fork 的 issue #1-4（本任务管理条目，作者均为 Rakanrkk）已用 `gh issue delete` 全部删除；PR #5（root-runtime → main draft）已用 `gh pr close` 关闭，未删除，未宣称合入。
- PR #5 关闭后 `root-runtime` 分支仍在远端（SHA `1e6d42a04805805cff40d3369b031cae0ac0da9b`），本地 266 个 commit 均保留，未被 workflow 自动删除。
- workflow 审查：`upstream-sync.yml` 的 `cleanup-merged-sync-branch` job 只在 PR `merged=true` 且 head 以 `chore/upstream-sync-` 开头时删分支，本 PR 不匹配（未 merge、head 是 root-runtime），未触发；`ci.yml` 没有 PR closed 删除逻辑。`pr-gate.yml` 文件已不存在于当前 HEAD。
- 当前范围更新：不再让 issue/PR 做前置，正常本地 commit/push/最终发版照常。多 owner 并行编码进行中（品牌统一 DSH SU、Root 自动授权、Root 路径功能），Git 写继续独占。
- 旧基线 `1e6d42a` + versionCode 11050431 双 ABI 正式签名包保留为历史，不再追加测试/hash/长文档维护。

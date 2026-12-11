#!/usr/bin/env bash
# dsh-Su WSL 原生 Git worktree 创建（fallback 背景：Codex create_worktree 拒绝 WSL UNC 源，
# 在 Linux 文件系统用原生 git 执行，禁止 Windows git 跨 UNC 写元数据）。
# 用法：
#   bash tooling/agents/worktrees.sh --ref <commit> [--repo <仓库>] [--parent <父目录>] [--only <name>] [--dry-run]
# 默认：--repo ~/projects/dsh-Go，--parent ~/projects/dsh-Su-worktrees
# 目标（name:branch）：
#   root-launch:feat/root-launch  root-compat:feat/root-compat  root-frameworks:test/root-frameworks
# 命名约束：禁止新增 root-runtime/ 前缀分支（root-runtime 分支已存在，refs/heads 前缀冲突）。
# 语义：--ref 必须是 Gitsteward 实际验收的 foundation commit，不猜 HEAD，不在上游裸 baseline 上展开。
# 幂等：worktree 已注册且分支指向一致 → 跳过；分支已存在但指向不同 → 报错，不移动；
#   路径已存在但未注册为 worktree → 报错，不覆盖。
# 边界：无任何删除操作；不 stage/commit/rebase/merge/reset/stash/push；不改主区内容，不复制未提交改动。
set -euo pipefail

REPO=${REPO:-$HOME/projects/dsh-Go}
PARENT=${PARENT:-$HOME/projects/dsh-Su-worktrees}
REF=
ONLY=
DRY=0

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO=${2:?--repo 需要值}; shift 2 ;;
    --parent) PARENT=${2:?--parent 需要值}; shift 2 ;;
    --ref) REF=${2:?--ref 需要值}; shift 2 ;;
    --only) ONLY=${2:?--only 需要值}; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    -h|--help)
      printf '用法: bash %s --ref <commit> [--repo <仓库>] [--parent <父目录>] [--only root-launch|root-compat|root-frameworks] [--dry-run]\n' "$0"
      exit 0 ;;
    *) printf '未知参数: %s\n' "$1" >&2; exit 2 ;;
  esac
done

[ -n "$REF" ] || { echo '缺少 --ref：必须是 Gitsteward 实际验收的 foundation commit' >&2; exit 2; }

command git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || { echo "不是 git 工作树: $REPO" >&2; exit 2; }
REPO_ABS=$(cd -- "$REPO" && pwd -P)
PARENT_ABS=$(realpath -m -- "$PARENT")

case "$PARENT_ABS" in
  "$REPO_ABS"|"$REPO_ABS"/*) echo "父目录在仓库内部，拒绝: $PARENT_ABS" >&2; exit 2 ;;
esac

SHA=$(command git -C "$REPO_ABS" rev-parse --verify "${REF}^{commit}") \
  || { echo "ref 无法解析: $REF" >&2; exit 2; }
echo "ref $REF -> $SHA"

g() { command git -C "$REPO_ABS" "$@"; }

registered() { # $1=绝对路径 → 是否注册为 worktree
  g worktree list --porcelain | awk -v p="$1" '
    /^worktree / { wt = substr($0, 10) }
    wt == p { found = 1 }
    END { exit !found }'
}
wt_branch() { # $1=绝对路径 → 注册分支 refs/heads/...（空串 = detached）
  g worktree list --porcelain | awk -v p="$1" '
    /^worktree / { wt = substr($0, 10); inb = (wt == p) }
    inb && /^branch / { br = substr($0, 8) }
    END { print br }'
}

fail=0
while IFS= read -r spec; do
  [ -n "$spec" ] || continue
  name=${spec%%:*}
  branch=${spec#*:}
  refbranch=refs/heads/$branch
  wt=$PARENT_ABS/$name

  if [ -n "$ONLY" ] && [ "$name" != "$ONLY" ]; then continue; fi

  case "$wt" in
    "$PARENT_ABS"|"$PARENT_ABS"/*) ;;
    *) echo "[$name] 路径不在父目录内，放弃: $wt" >&2; fail=1; continue ;;
  esac

  branch_tip=
  if g show-ref --verify --quiet "$refbranch"; then
    branch_tip=$(g rev-parse --verify "$refbranch")
    if [ "$branch_tip" != "$SHA" ]; then
      echo "[$name] 分支 $branch 已存在但指向 $branch_tip（目标 $SHA），不重用、不移动" >&2
      fail=1
      continue
    fi
  fi

  if [ -e "$wt" ]; then
    if registered "$wt"; then
      wb=$(wt_branch "$wt")
      if [ "$wb" = "$refbranch" ] && [ -n "$branch_tip" ]; then
        echo "[$name] 已就绪，跳过: $wt ($branch @ $branch_tip)"
        continue
      fi
      echo "[$name] $wt 已注册为其他 worktree（${wb:-detached}），与目标不一致，不改动" >&2
      fail=1
      continue
    fi
    echo "[$name] 路径已存在且未注册为 worktree，不覆盖: $wt" >&2
    fail=1
    continue
  fi

  if [ "$DRY" -eq 1 ]; then
    if [ -n "$branch_tip" ]; then
      echo "[$name] dry-run: worktree add $wt $branch（重用既有分支）"
    else
      echo "[$name] dry-run: worktree add -b $branch $wt $SHA"
    fi
    continue
  fi

  mkdir -p -- "$PARENT_ABS"
  if [ -n "$branch_tip" ]; then
    g worktree add -- "$wt" "$branch"
  else
    g worktree add -b "$branch" -- "$wt" "$SHA"
  fi
  actual=$(command git -C "$wt" rev-parse --verify HEAD)
  if [ "$actual" != "$SHA" ]; then
    echo "[$name] 创建后 HEAD $actual 与目标 $SHA 不一致" >&2
    fail=1
    continue
  fi
  echo "[$name] 已创建: $wt ($branch @ $SHA)"
done <<SPECS
root-launch:feat/root-launch
root-compat:feat/root-compat
root-frameworks:test/root-frameworks
SPECS

echo
g worktree list
if [ "$fail" -ne 0 ]; then
  echo '部分目标未完成（见上方 [name] 行），不做删除、不做回退。' >&2
  exit 1
fi

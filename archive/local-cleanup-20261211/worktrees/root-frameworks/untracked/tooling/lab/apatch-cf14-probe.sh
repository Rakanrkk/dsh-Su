#!/usr/bin/env bash
# 用法：apatch-cf14-probe.sh <build_id> <branch> <target>
# 只读探测 ci.android.com 给定 build 的 artifact 列表页，提取 zip/tar.gz 文件名。
set -euo pipefail
BUILD=${1:?build}
BRANCH=${2:?branch}
TARGET=${3:?target}
PAGE=/tmp/apatch-cf-probe.html
curl -sS "https://ci.android.com/builds/submitted/${BUILD}/${BRANCH}/latest/${TARGET}" -o "$PAGE" -w "page HTTP %{http_code} size=%{size_download}\n"
echo "== zip/tar.gz strings =="
grep -oE '"[a-zA-Z0-9_./-]+\.(zip|tar\.gz)"' "$PAGE" | head -20 || true
echo "== aosp_cf strings =="
grep -oE '"?aosp_cf[a-zA-Z0-9_.-]*' "$PAGE" | sort -u | head -20 || true
echo "== artifact JSVariables =="
grep -oE '"artifact":"[^"]*"' "$PAGE" | head -5 || true
grep -oE '"target":"[^"]*"' "$PAGE" | head -5 || true
grep -oE '"branch":"[^"]*"' "$PAGE" | head -5 || true
grep -oE '"buildId":"[^"]*"' "$PAGE" | head -5 || true

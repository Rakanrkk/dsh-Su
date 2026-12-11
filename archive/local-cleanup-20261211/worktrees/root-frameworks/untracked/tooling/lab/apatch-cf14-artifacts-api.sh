#!/usr/bin/env bash
# 用法：apatch-cf14-artifacts-api.sh <build_id> <target>
# 用 AOSP build API v2 公开端点列出 artifact 名单（无需认证的 public build 才可用）。
set -euo pipefail
BUILD=${1:?build}
TARGET=${2:?target}
URL="https://androidbuildinternal.googleapis.com/android/build/v2/builds/${BUILD}/targets/${TARGET}/attempts/latest/artifacts?maxResults=200"
curl -sS "$URL" -w "\nHTTP %{http_code}\n" | head -c 4000

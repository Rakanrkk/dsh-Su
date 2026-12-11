#!/usr/bin/env bash
# 用法：apatch-cf14-build-info-api.sh <build_id> <target>
# 公开 AOSP build API v2：build info，用于验证 target 是否真实存在。
set -euo pipefail
BUILD=${1:?build}
TARGET=${2:?target}
URL="https://androidbuildinternal.googleapis.com/android/build/v2/builds/${BUILD}/targets/${TARGET}/attempts/latest"
curl -sS "$URL" -w "\nHTTP %{http_code}\n" | head -c 3000

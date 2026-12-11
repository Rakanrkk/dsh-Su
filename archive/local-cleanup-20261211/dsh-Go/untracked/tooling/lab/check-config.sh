#!/usr/bin/env bash
# 构建配置层验收重跑器：按输入哈希记录结果，输入没变不重复跑。
# 依据 notes/config-validation.md 的验收口径实现。
#
# 用法：bash tooling/lab/check-config.sh [--force]
#   --force  忽略同哈希已记录结果，强制重跑
#
# 验收对象（独立基础层，不含完整 APK、不含 root 后端编译、不碰模拟器/设备）：
#   1. tooling/test_build_root_apk.sh：build-root-apk.sh 的 dry-run 参数保留
#      + dart-define override 的真实入口（带 DSH_UPDATE_REPO=Rakanrkk/dsh-Su）
#   2. 负对照：root_update_config_sources_test.dart 不带 dart-define，
#      预期失败且失败点必须是值断言（Actual: 'ccch1mneyyy/dsh-go'）
#   3. mirror_config_test.dart 默认构建（原版 ccch1mneyyy/dsh-go 更新源，无 defines）
#   4. Gradle generateArm64DebugBuildConfig + processArm64DebugMainManifest 两侧：
#      默认（upstream 身份）vs -Pdsh.rootRuntime=true（root 身份），并断言生成物
#
# 日志与结果记录在 notes/config-validation-logs/。
# 退出码：0 全部通过；1 有检查失败或已记录失败；2 Gradle 被占用（只报告，不杀进程）。
set -uo pipefail

FORCE=0
[[ "${1:-}" == --force ]] && FORCE=1

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT" || exit 1
# shellcheck disable=SC1091
source tooling/env.sh
export DSH_TEST_FONT_DIR=/usr/share/fonts/opentype/noto

LOGDIR="$ROOT/notes/config-validation-logs"
mkdir -p "$LOGDIR"
TS=$(date +%Y%m%d-%H%M%S)
RUNLOG="$LOGDIR/$TS"

INPUTS=(
  tooling/build-root-apk.sh tooling/build-apk.sh tooling/test_build_root_apk.sh tooling/env.sh
  app/test/update/root_update_config_sources_test.dart app/test/update/root_update_config_test.dart
  app/test/update/mirror_config_test.dart app/test/support/test_fonts.dart app/test/flutter_test_config.dart
  app/lib/update/update_config.dart app/lib/update/checker.dart app/lib/update/release.dart
  app/android/app/build.gradle.kts app/android/app/src/main/AndroidManifest.xml
)
key=$(sha256sum "${INPUTS[@]}" | sha256sum | cut -c1-16)
tsv="$LOGDIR/results.tsv"

cached=$(awk -F'\t' -v k="$key" '$1 == k { print; exit }' "$tsv" 2>/dev/null)
if [[ -n $cached && $FORCE == 0 ]]; then
  result=$(printf '%s' "$cached" | awk -F'\t' '{ print $3 }')
  echo "输入未变（key=$key），沿用已记录结果：$result"
  echo "记录行：$cached"
  [[ $result == PASS ]] && exit 0 || exit 1
fi
echo "输入 key=$key$( ((FORCE)) && echo '（--force 重跑）')，开始验收，日志：$RUNLOG"
mkdir -p "$RUNLOG"

# Gradle 独占：已有 daemon 说明别人可能正在用，只报告不杀。
if pgrep -f GradleDaemon >/dev/null 2>&1; then
  echo "已有 Gradle daemon 在运行（非本脚本启动）；按约定只报告，不杀进程。" >&2
  echo "请与当前 Gradle owner 协调后再跑。" >&2
  exit 2
fi

fail=0
step() { echo; echo "### $*"; }

step "1/4 tooling/test_build_root_apk.sh（dry-run 参数保留 + dart-define override 入口）"
bash tooling/test_build_root_apk.sh >"$RUNLOG/01-test_build_root_apk.log" 2>&1 \
  || { fail=1; echo "FAIL：见 $RUNLOG/01-test_build_root_apk.log"; }
grep -q 'root build identity checks passed' "$RUNLOG/01-test_build_root_apk.log" \
  && echo "PASS（log: root build identity checks passed）" || { fail=1; echo "FAIL：结尾标记缺失"; }

step "2/4 负对照：sources 测试不带 dart-define（预期失败在值断言上）"
(cd app && flutter test test/update/root_update_config_sources_test.dart) \
  >"$RUNLOG/02-negative-control-no-define.log" 2>&1 && {
    fail=1
    echo "FAIL：不带 define 竟然通过——override 可能是假覆盖，检查用例入口"
  }
grep -q "Actual: 'ccch1mneyyy/dsh-go'" "$RUNLOG/02-negative-control-no-define.log" \
  && echo "PASS（失败点正确：默认值是 upstream repo）" \
  || { fail=1; echo "FAIL：失败点不是值断言（可能是环境问题，如测试字体），见 02 log"; }

step "3/4 mirror_config_test.dart 默认构建（原版更新源）"
(cd app && flutter test test/update/mirror_config_test.dart) \
  >"$RUNLOG/03-mirror-config-defaults.log" 2>&1 \
  && grep -q 'All tests passed!' "$RUNLOG/03-mirror-config-defaults.log" \
  && echo "PASS" || { fail=1; echo "FAIL：见 $RUNLOG/03-mirror-config-defaults.log"; }

step "4/4 Gradle generateBuildConfig + processMainManifest 两侧"
gradlew() { (cd app/android && ./gradlew --console=plain "$@"); }
BC=app/build/app/generated/source/buildConfig/arm64/debug/io/github/ccch1mneyyy/dsh_app/BuildConfig.java
MM=app/build/app/intermediates/merged_manifest/arm64Debug/processArm64DebugMainManifest/AndroidManifest.xml

gradlew :app:generateArm64DebugBuildConfig :app:processArm64DebugMainManifest \
  >"$RUNLOG/04a-gradle-default.log" 2>&1 || { fail=1; echo "FAIL：默认侧 gradle 任务"; }
grep -q 'ROOT_RUNTIME = false' "$BC" && grep -q 'package="io.github.ccch1mneyyy.dsh_app"' "$MM" \
  && grep -q 'android:label="DSH Go"' "$MM" \
  && echo "PASS：默认侧 ROOT_RUNTIME=false / dsh_app / DSH Go" \
  || { fail=1; echo "FAIL：默认侧生成物断言不过"; }

gradlew -Pdsh.rootRuntime=true :app:generateArm64DebugBuildConfig :app:processArm64DebugMainManifest \
  >"$RUNLOG/04b-gradle-root.log" 2>&1 || { fail=1; echo "FAIL：root 侧 gradle 任务"; }
grep -q 'ROOT_RUNTIME = true' "$BC" && grep -q 'package="io.github.rakanrkk.dsh_su"' "$MM" \
  && grep -q 'android:label="DSH SU"' "$MM" \
  && echo "PASS：root 侧 ROOT_RUNTIME=true / dsh_su / DSH SU" \
  || { fail=1; echo "FAIL：root 侧生成物断言不过"; }

gradlew --stop >"$RUNLOG/04c-gradle-stop.log" 2>&1

echo
if ((fail)); then
  result=FAIL
  echo "OVERALL: FAIL（key=$key，日志：$RUNLOG）"
else
  result=PASS
  echo "OVERALL: PASS（key=$key，日志：$RUNLOG）"
fi
printf '%s\t%s\t%s\t%s\n' "$key" "$(date -Is)" "$result" "$RUNLOG" >>"$tsv"
exit $fail

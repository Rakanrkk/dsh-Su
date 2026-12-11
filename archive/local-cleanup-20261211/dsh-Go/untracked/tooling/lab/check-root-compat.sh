#!/usr/bin/env bash
# 用法：bash tooling/lab/check-root-compat.sh [--skip-task-list]
# 兼容组 root 相关 JVM 单测定向验证：RuntimeMountGuardTest / RuntimeResetMountGuardTest /
# GuestAgentsModeTest，x64 与 arm64 Debug 各跑一次默认构建与 -Pdsh.rootRuntime=true 构建。
# 用 flock ~/.cache/dsh-go/gradle.lock 串行，日志在 tooling/lab/logs/。
set -uo pipefail
cd "$(dirname "$0")/../.."

source tooling/env.sh
mkdir -p tooling/lab/logs ~/.cache/dsh-go
LOG=tooling/lab/logs/check-root-compat-$(date +%Y%m%d-%H%M%S).log
exec > >(tee -a "$LOG") 2>&1

# 参与文件 hash（测试 + 被测源码），复验依据
HASH_BEFORE=$(sha256sum \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeMountGuardTest.kt \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeResetMountGuardTest.kt \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/GuestAgentsModeTest.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/GuestSetup.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeInstaller.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/PhoneStorage.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/MountInfo.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/MountGuard.kt \
  2>&1)
echo "== input hashes =="; echo "$HASH_BEFORE"
echo "$HASH_BEFORE" > tooling/lab/logs/compat-hashes-before.txt

# Flutter 侧准备（复用官方流程，不升级依赖）
( cd app && flutter pub get ) || exit $?

TASKS=
if [ "${1:-}" != "--skip-task-list" ]; then
  flock ~/.cache/dsh-go/gradle.lock bash -c \
    'cd app/android && ./gradlew :app:tasks --all | grep -i "DebugUnitTest"' || exit $?
fi
TASKS="testX64DebugUnitTest testArm64DebugUnitTest"

FAIL=0
for ROOTFLAG in "" "-Pdsh.rootRuntime=true"; do
  LABEL=$([ -z "$ROOTFLAG" ] && echo default || echo root)
  flock ~/.cache/dsh-go/gradle.lock \
    bash -c "cd app/android && ./gradlew $ROOTFLAG :app:$TASKS \
      --tests '*RuntimeMountGuardTest' --tests '*RuntimeResetMountGuardTest' --tests '*GuestAgentsModeTest'"
  RC=$?
  echo "== $LABEL (flags: '$ROOTFLAG') exitcode=$RC =="
  [ $RC -ne 0 ] && FAIL=1
done

HASH_AFTER=$(sha256sum \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeMountGuardTest.kt \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeResetMountGuardTest.kt \
  app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/GuestAgentsModeTest.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/GuestSetup.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeInstaller.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/PhoneStorage.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/MountInfo.kt \
  app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/MountGuard.kt \
  2>&1)
echo "$HASH_AFTER" > tooling/lab/logs/compat-hashes-after.txt
if [ "$HASH_BEFORE" != "$HASH_AFTER" ]; then
  echo "== INPUTS CHANGED DURING RUN: re-run needed for affected units =="
fi

echo "== overall exitcode=$FAIL (0=all pass) =="
exit $FAIL

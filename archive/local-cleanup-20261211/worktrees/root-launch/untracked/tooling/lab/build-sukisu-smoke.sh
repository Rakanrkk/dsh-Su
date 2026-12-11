#!/usr/bin/env bash

# Usage: bash tooling/lab/build-sukisu-smoke.sh
# Builds one x64 debug Suki APK from the current root-launch snapshot using
# the normal build-minute versionCode; manual versionCodes are rejected.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT"
LOCK="$HOME/.cache/dsh-go/gradle.lock"
if (($#)); then
  echo "usage: tooling/lab/build-sukisu-smoke.sh; the versionCode is generated automatically" >&2
  exit 64
fi
BUILD_CODE=$(python3 tooling/build_number.py)
python3 tooling/build_number.py --check "$BUILD_CODE" >/dev/null

mkdir -p "$HOME/.cache/dsh-go" "$ROOT/tooling/lab/logs"
exec 9>"$LOCK"
flock 9

build_log="$ROOT/tooling/lab/logs/build-sukisu-smoke-$(date -u +%Y%m%dT%H%M%SZ).log"
{
  echo "snapshot_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "git_head=$(git rev-parse HEAD)"
  echo "version_code=$BUILD_CODE"
  echo "version_code_source=tooling/build_number.py"
  git status --short
  if [[ -e $ROOT/runtime/out/x86_64/assets/runtime/manifest.json ]]; then
    echo "runtime_out_link=$(readlink "$ROOT/runtime/out/x86_64" || true)"
    runtime_manifest="$ROOT/runtime/out/x86_64/assets/runtime/manifest.json"
    runtime_rootfs_name=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["rootfs"])' "$runtime_manifest")
    sha256sum "$runtime_manifest" "$ROOT/runtime/out/x86_64/assets/runtime/$runtime_rootfs_name"
  fi
  find app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime app/android/app/src/main/assets/root-runtime app/android/app/src/test/kotlin/io/github/ccch1mneyyy/dsh_app/runtime -type f -print0 |
    xargs -0 sha256sum
} > "$build_log"

set +e
source "$ROOT/tooling/env.sh"
tooling/build-root-apk.sh --debug -f x64 --keep-daemon -n "$BUILD_CODE"
status=$?
set -e

{
  echo "build_exit=$status"
  echo "finished_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  if [[ $status -eq 0 ]]; then
    apk="$ROOT/app/build/app/outputs/flutter-apk/app-x64-debug.apk"
    if [[ -f $apk ]]; then
      echo "apk_path=$apk"
      sha256sum "$apk"
      sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
      aapt2=$(find "$sdk/build-tools" -mindepth 2 -maxdepth 2 -name aapt2 2>/dev/null | sort -V | tail -n 1)
      "$aapt2" dump badging "$apk" | sed -n '/^package:/p'
      manifest_entry=$(unzip -Z1 "$apk" | grep -E '(^|/)assets/runtime/manifest.json$' | head -n 1)
      [[ -n $manifest_entry ]] || { echo "bundle_manifest=missing" >&2; exit 65; }
      unzip -l "$apk" | awk -v entry="$manifest_entry" '$4 == entry {print "bundle_manifest=" $1 " " $4}'
      unzip -l "$apk" | awk '/lib\/x86_64\/libapp.so/ {print "x64_libapp=" $1 " " $4}'
      manifest_data=$(mktemp)
      unzip -p "$apk" "$manifest_entry" > "$manifest_data"
      rootfs_entry=$(python3 -c 'import json,sys; print("assets/runtime/" + json.load(open(sys.argv[1]))["rootfs"])' "$manifest_data")
      unzip -l "$apk" | awk -v entry="$rootfs_entry" '$4 == entry {print "bundle_rootfs=" $1 " " $4}'
      python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); print("abi="+m["abi"]); print("rootfs="+m["rootfs"]); print("rootfs_sha256="+str(m.get("rootfsSha256")))' "$manifest_data"
      rm -f "$manifest_data"
      apksigner=$(find "$sdk/build-tools" -mindepth 2 -maxdepth 2 -name apksigner 2>/dev/null | sort -V | tail -n 1)
      "$apksigner" verify --print-certs "$apk" |
        sed -n '/^Signer #1 certificate SHA-256 digest:/p'
      artifact_dir="$ROOT/app/build/lab-artifacts"
      mkdir -p "$artifact_dir"
      artifact_hash=$(sha256sum "$apk" | awk '{print $1}')
      artifact="$artifact_dir/dsh-su-x64-debug-$BUILD_CODE-$artifact_hash.apk"
      [[ -e $artifact ]] || cp "$apk" "$artifact"
      sha256sum "$artifact"
      echo "artifact_path=$artifact"
    fi
  fi
} >> "$build_log"

echo "smoke log: $build_log"
exit "$status"

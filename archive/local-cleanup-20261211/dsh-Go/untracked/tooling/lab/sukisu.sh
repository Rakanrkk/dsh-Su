#!/usr/bin/env bash
# 用法：tooling/lab/sukisu.sh setup|start|wait|status|stop|shim|insmod|manager|probe
# SukiSU Ultra 独立实验 AVD：dsh-su-sukisu-api36，emulator-5586，profile ~/dev/avd/profiles/sukisu。
# 只写本 profile 目录；绝不写 SDK 系统镜像（当前为 Magisk ramdisk）或其他 AVD。
# 所有 ADB 调用固定 -s emulator-5586，操作前校验 qemu=1 与 AVD 名；永不 kill-server，不触物理设备。
set -euo pipefail
PROJECT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
if [[ -f "$PROJECT/tooling/env.sh" ]]; then source "$PROJECT/tooling/env.sh"; fi
: "${ANDROID_HOME:?请先设置 ANDROID_HOME 或加载 tooling/env.sh}"
LAB_NAME=dsh-su-sukisu-api36
LAB_PORT=5586
SERIAL="emulator-$LAB_PORT"
export ANDROID_AVD_HOME="${DSH_LAB_HOME:-$HOME/dev/avd/profiles/sukisu}"
LAB_ROOT="$ANDROID_AVD_HOME"
AVD_DIR="$LAB_ROOT/$LAB_NAME.avd"
STORE_DIR="$LAB_ROOT/store"
STATE_DIR="$LAB_ROOT/state"
SHIM_DIR="$LAB_ROOT/shim"
PRISTINE="$HOME/dev/avd/backups/20261102T194623Z/ramdisk.img"
PRISTINE_SHA256=e1e798efba67b02c6813946283d94c6a33e55a30514865e1efe4b9b0c81fbac0
SYSIMG='system-images;android-36;default;x86_64'
ADB="$ANDROID_HOME/platform-tools/adb"
EMULATOR="$ANDROID_HOME/emulator/emulator"
mkdir -p "$STATE_DIR"
ad() { "$ADB" -s "$SERIAL" "$@"; }
owned_device() {
  local name
  name=$(ad emu avd name 2>/dev/null | tr -d '\r' | head -1)
  [[ "$name" == "$LAB_NAME" ]] || { echo "目标不是专用 AVD：$SERIAL ($name)" >&2; return 1; }
  [[ $(ad shell getprop ro.kernel.qemu | tr -d '\r') == 1 ]]
}
case "${1:-status}" in
  setup)
    [[ -f "$PRISTINE" ]] || { echo "缺少 pristine 备份：$PRISTINE" >&2; exit 1; }
    echo "$PRISTINE_SHA256  $PRISTINE" | sha256sum -c -
    sdkmanager --sdk_root="$ANDROID_HOME" --list_installed | grep -q "$SYSIMG" || \
      sdkmanager --sdk_root="$ANDROID_HOME" "$SYSIMG"
    if [[ ! -f "$ANDROID_AVD_HOME/$LAB_NAME.ini" ]]; then
      echo no | avdmanager create avd --name "$LAB_NAME" --package "$SYSIMG" --device pixel_7
      mkdir -p "$LAB_ROOT"
      avdmanager move avd --name "$LAB_NAME" --path "$AVD_DIR"
    fi
    grep -q "path=$AVD_DIR" "$ANDROID_AVD_HOME/$LAB_NAME.ini" || { echo "AVD ini path 不符" >&2; exit 1; }
    sed -i 's/^hw.cpu.ncore=.*/hw.cpu.ncore=2/; s/^hw.ramSize=.*/hw.ramSize=1536/' "$AVD_DIR/config.ini"
    cp "$PRISTINE" "$AVD_DIR/ramdisk.img"
    sha256sum "$AVD_DIR/ramdisk.img"
    "$EMULATOR" -accel-check
    echo "setup 完成：$AVD_DIR（pristine ramdisk，未改 SDK 共享镜像）"
    ;;
  start)
    if "$ADB" devices | grep -q "^$SERIAL"; then
      owned_device && { echo "$SERIAL 已运行"; exit 0; }
      echo "端口 $LAB_PORT 被其他设备占用，拒绝启动" >&2; exit 1
    fi
    test -f "$ANDROID_AVD_HOME/$LAB_NAME.ini"
    lab_options=(-memory "${DSH_LAB_MEMORY:-1536}" -cores "${DSH_LAB_CORES:-2}" \
      -ramdisk "${DSH_LAB_RAMDISK:-$AVD_DIR/ramdisk.img}")
    if [[ -n "${DSH_LAB_KERNEL:-}" ]]; then lab_options+=(-kernel "$DSH_LAB_KERNEL"); fi
    exec "$EMULATOR" -avd "$LAB_NAME" -port "$LAB_PORT" -no-window -no-audio -no-boot-anim \
      -gpu swiftshader -skin 720x1280 -dpi-device 240 "${lab_options[@]}" \
      -no-snapshot-load -writable-system >"$STATE_DIR/emulator.log" 2>&1 </dev/null
    ;;
  wait)
    boot_deadline=$(( $(date +%s) + 300 ))
    while (( $(date +%s) < boot_deadline )); do
      if [[ $(ad shell getprop sys.boot_completed 2>/dev/null | tr -d '\r') == 1 ]]; then
        owned_device
        ad root >/dev/null
        ad wait-for-device
        ad shell id
        ad shell uname -r
        echo "模拟器就绪：$SERIAL"
        exit 0
      fi
      sleep 2
    done
    echo "模拟器未在启动期限内就绪，查看 $STATE_DIR/emulator.log" >&2
    exit 1
    ;;
  status)
    "$EMULATOR" -accel-check | head -3
    ad get-state
    owned_device
    ad shell id
    ad shell uname -r
    ;;
  stop)
    owned_device
    ad emu kill
    ;;
  shim)
    mkdir -p "$SHIM_DIR"
    cat >"$SHIM_DIR/adb" <<EOF
#!/usr/bin/env bash
export ANDROID_SERIAL="$SERIAL"
exec "$ADB" -s "$SERIAL" "\$@"
EOF
    chmod +x "$SHIM_DIR/adb"
    echo "第三方裸 adb 隔离用法：PATH=\"$SHIM_DIR:\$PATH\" ANDROID_SERIAL=$SERIAL <命令>"
    ;;
  insmod)
    ko="${2:-$STORE_DIR/lkm-x86_64-android15-6.6_kernelsu.ko}"
    [[ -f "$ko" ]] || { echo "缺少 LKM：$ko" >&2; exit 1; }
    owned_device
    ad root >/dev/null
    ad push "$ko" /data/local/tmp/ksu.ko >/dev/null
    ad shell insmod /data/local/tmp/ksu.ko
    ad shell 'grep -i ksu /proc/modules || true'
    ad shell 'dmesg | tail -5'
    ;;
  manager)
    apk="${2:-$STORE_DIR/SukiSU_v4.3.0_41100-release.apk}"
    [[ -f "$apk" ]] || { echo "缺少管理器 APK：$apk" >&2; exit 1; }
    owned_device
    ad install -r "$apk"
    ;;
  probe)
    owned_device
    echo "== identity"; ad shell id; ad shell uname -a; ad shell cat /proc/version
    echo "== kernel config"; ad shell zcat /proc/config.gz 2>/dev/null | grep -E '^CONFIG_(MODULES|MODULE_SIG|MODULE_SIG_FORCE|MODVERSIONS|KPROBES|LOCALVERSION|KSU|HAVE_KSU|DEVMEM)' || echo "(config.gz 不可用)"
    echo "== ksu symbols"; ad shell 'grep -wE "ksu|ksud|sukisu" /proc/kallsyms 2>/dev/null | head -5 || true'
    echo "== modules"; ad shell 'cat /proc/modules 2>/dev/null | head -5'
    ;;
  *) echo "用法：$0 setup|start|wait|status|stop|shim|insmod|manager|probe" >&2; exit 2 ;;
esac

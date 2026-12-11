#!/usr/bin/env bash
# 用法：tooling/lab/sukisu.sh setup|patch|start|wait|status|stop|shim|manager|probe
# SukiSU Ultra 独立 AVD：dsh-su-sukisu-api36，emulator-5586，profile ~/dev/avd/profiles/sukisu。
# 只写本 profile；不改 SDK 共享镜像（当前 Magisk）；不碰其他 AVD；不 kill-server；不触物理设备。
set -euo pipefail
PROJECT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
if [[ -f "$PROJECT/tooling/env.sh" ]]; then source "$PROJECT/tooling/env.sh"; fi
: "${ANDROID_HOME:?请先设置 ANDROID_HOME 或加载 tooling/env.sh}"
LAB_NAME=dsh-su-sukisu-api36
LAB_PORT=5586
SERIAL="emulator-$LAB_PORT"
export ANDROID_AVD_HOME="${DSH_LAB_HOME:-$HOME/dev/avd/profiles/sukisu}"
export ANDROID_SDK_HOME="$ANDROID_HOME"
export ANDROID_PREFS_ROOT="$ANDROID_AVD_HOME"
export ANDROID_USER_HOME="$ANDROID_AVD_HOME"
LAB_ROOT="$ANDROID_AVD_HOME"
AVD_DIR="$LAB_ROOT/$LAB_NAME.avd"
STORE_DIR="$LAB_ROOT/store"
STATE_DIR="$LAB_ROOT/state"
SHIM_DIR="$LAB_ROOT/shim"
PRISTINE="$HOME/dev/avd/backups/20261102T194623Z/ramdisk.img"
PRISTINE_SHA256=e1e798efba67b02c6813946283d94c6a33e55a30514865e1efe4b9b0c81fbac0
PATCHED="$LAB_ROOT/ramdisk-sukisu-patched.img"
PATCHED_SHA256=236093e5e2893ff0e7a40f6d0f94a78d85110da85fade3762f0bb0763ab819e3
KMI=android15-6.6
ADB="$ANDROID_HOME/platform-tools/adb"
EMU="$ANDROID_HOME/emulator/emulator"
mkdir -p "$STATE_DIR"
ad() { "$ADB" -s "$SERIAL" "$@"; }
owned_device() {
  local name
  name=$(ad emu avd name 2>/dev/null | tr -d '\r' | head -1)
  [[ "$name" == "$LAB_NAME" ]] || { echo "目标不是专用 AVD：$SERIAL ($name)" >&2; return 1; }
  [[ $(ad shell getprop ro.kernel.qemu | tr -d '\r') == 1 ]]
}
service_status() { systemctl is-active dsh-su-sukisu.service 2>/dev/null || true; }
case "${1:-status}" in
  setup)
    [[ -f "$PRISTINE" ]] || { echo "缺少 pristine 备份：$PRISTINE" >&2; exit 1; }
    echo "$PRISTINE_SHA256  $PRISTINE" | sha256sum -c -
    if [[ ! -f "$ANDROID_AVD_HOME/$LAB_NAME.ini" ]]; then
      echo no | avdmanager create avd --name "$LAB_NAME" --package 'system-images;android-36;default;x86_64' --device pixel_7
      avdmanager move avd --name "$LAB_NAME" --path "$AVD_DIR"
    fi
    grep -q "path=$AVD_DIR" "$ANDROID_AVD_HOME/$LAB_NAME.ini" || { echo "AVD ini path 不符" >&2; exit 1; }
    sed -i 's/^hw.cpu.ncore=.*/hw.cpu.ncore=2/; s/^hw.ramSize=.*/hw.ramSize=2560/' "$AVD_DIR/config.ini"
    "$EMU" -accel-check
    echo "setup 完成：$AVD_DIR"
    ;;
  patch)
    [[ -f "$PRISTINE" ]] || { echo "缺少 pristine 备份" >&2; exit 1; }
    echo "$PRISTINE_SHA256  $PRISTINE" | sha256sum -c -
    "$ADB" -s "$SERIAL" root >/dev/null
    "$ADB" -s "$SERIAL" shell "mkdir -p /data/local/tmp/ksu-payload /data/local/tmp/ksu-patch-out"
    "$ADB" -s "$SERIAL" push "$PRISTINE" /data/local/tmp/ksu-payload/ramdisk.img >/dev/null
    "$ADB" -s "$SERIAL" push "$STORE_DIR/lkm-x86_64-$KMI_kernelsu.ko" /data/local/tmp/ksu-payload/lkm.ko >/dev/null
    "$ADB" -s "$SERIAL" shell "cp /data/local/tmp/ksud /data/local/tmp/ksud-run; chmod 700 /data/local/tmp/ksud-run; /data/local/tmp/ksud-run boot-patch --ramdisk --boot /data/local/tmp/ksu-payload/ramdisk.img --kmi $KMI --allow-shell --module /data/local/tmp/ksu-payload/lkm.ko --out /data/local/tmp/ksu-patch-out 2>&1 | tail -30"
    out=$(ad shell "ls -1 /data/local/tmp/ksu-patch-out | grep kernelsu_patched | tail -1" | tr -d '\r')
    [[ -n "$out" ]] || { echo "未生成 patched ramdisk" >&2; exit 1; }
    ad pull "/data/local/tmp/ksu-patch-out/$out" "$PATCHED" >/dev/null
    echo "$PATCHED_SHA256  $PATCHED" | sha256sum -c -
    echo "已生成 $PATCHED"
    ;;
  start)
    if [[ $(service_status) == active ]]; then echo "systemd 单元已运行"; else
      systemctl start dsh-su-sukisu.service
    fi
    ;;
  wait)
    boot_deadline=$(( $(date +%s) + 300 ))
    while (( $(date +%s) < boot_deadline )); do
      if [[ $(ad shell getprop sys.boot_completed 2>/dev/null | tr -d '\r') == 1 ]]; then
        owned_device
        ad root >/dev/null
        ad wait-for-device
        echo "模拟器就绪：$SERIAL"
        exit 0
      fi
      sleep 2
    done
    echo "未在期限内就绪，查看 $STATE_DIR/emulator-patched.log" >&2; exit 1
    ;;
  status)
    "$EMU" -accel-check | head -3
    service_status
    ad get-state
    owned_device
    ad shell id
    ad shell uname -r
    ad shell /data/adb/ksud debug info
    ;;
  stop)
    owned_device
    systemctl stop dsh-su-sukisu.service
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
  manager)
    ad install -r "$STORE_DIR/SukiSU_v4.3.0_41100-release.apk"
    ad shell "pm path com.sukisu.ultra; /data/adb/ksud feature set su_compat 1"
    ;;
  probe)
    owned_device
    echo '== ksud info'; ad shell /data/adb/ksud debug info
    echo '== feature'; ad shell /data/adb/ksud feature list | head -10
    echo '== su compat'; ad shell '/system/xbin/su root id; /system/xbin/su 1000 id'
    echo '== manager'; ad shell pm path com.sukisu.ultra
    echo '== dmesg'; ad shell 'dmesg | grep -i "KernelSU" | tail -8'
    ;;
  *) echo "用法：$0 setup|patch|start|wait|status|stop|shim|manager|probe" >&2; exit 2 ;;
esac

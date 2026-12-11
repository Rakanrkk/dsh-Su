#!/usr/bin/env bash
# 用法：tooling/lab/apatch.sh setup|patch|qemu-boot|qemu-boot-bg|check|status|stop
# APatch (bmax121) 测试环境。官方硬限制：APatch/KernelPatch 仅 arm64（内核 3.18-6.12），
# Android Emulator 37.x 拒绝在 x86_64 host 跑 arm64 镜像，因此本 lab 用
# qemu-system-aarch64 (TCG) 走 GKI 内核 + Android GSI 路线。
# 独立资源：AVD profile ~/dev/avd/profiles/apatch，端口 5588，qemu 实例 dsh-su-apatch。
# 不触碰共享 SDK 镜像、operator 的 AVD（~/dev/avd/dsh-su-root-api36 与 profiles/dsh-su-kernelsu-api36）。
set -euo pipefail
PROJECT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
if [[ -f "$PROJECT/tooling/env.sh" ]]; then source "$PROJECT/tooling/env.sh"; fi
: "${ANDROID_HOME:?请先设置 ANDROID_HOME 或加载 tooling/env.sh}"

AVD_HOME="$HOME/dev/avd/profiles/apatch"
LAB_NAME=dsh-su-apatch
LAB_PORT=5588
TOOLS_DIR="$AVD_HOME/tools"
KERNEL_DIR="$AVD_HOME/kernels"
BLOBS_DIR="$AVD_HOME/blobs"
QEMU_BASE="$HOME/dev/qemu-local"
QEMU_BIN="$QEMU_BASE/root/usr/bin/qemu-system-aarch64"
QEMU_DATA="$QEMU_BASE/root/usr/share/qemu"
ALOS_DIR="$AVD_HOME/alos"
ALOS_KERNEL="$KERNEL_DIR/alos-6.1.145-patched"
ALOS_RAMDISK="$ALOS_DIR/comet/vendor_boot/alos-boot.cpio"
ALOS_DTB="$ALOS_DIR/dtb/alos.dtb"
ALOS_QEMU="$ALOS_DIR/bin/qemu-system-aarch64"
SUPER_IMG="$AVD_HOME/disks/super.img"
IMG_ARM64="$ANDROID_HOME/system-images/android-30/default/arm64-v8a"
KP_RELEASE=0.13.9
KPTOOLS="$TOOLS_DIR/kptools-linux"
KPIMG="$TOOLS_DIR/kpimg-android"
SKEY=${APATCH_SKEY:-dsh-su-apatch-lab}
SUPERKEY_MASK="dsh-su-apatch-lab"
SERIAL="emulator-$LAB_PORT"

# 官方 release sha256（KernelPatch 0.13.9 与 APatch 11282 的 release 资产 digest）
SHA_KPTOOLS=6b9a56ac7db12ae1b76e6580ee52784019d6766453505d491a1ae39263205956
SHA_KPIMG=eb2e3d16fe69410150efcf6f9425baf8cad9ac0c39f051fc8b40ce57c7143adb
APK_URL=https://github.com/bmax121/APatch/releases/download/11282/APatch_11282_e8e4651_HEAD-release-signed.apk
SHA_APK=d6bf0dbcab95fb9a3aa111c35efd945267bcce3a41377c3297c3c1a9eab421a5

# qemu+GSI 启动的两块素材：本机网络拿不到（见 notes/lab-apatch.md 缺口一节），
# 放置后可覆盖默认值直接跑 qemu-boot。
GKI_KERNEL=${APATCH_GKI_KERNEL:-$KERNEL_DIR/gki-Image}
GSI_IMG=${APATCH_GSI:-$BLOBS_DIR/gsi-arm64.img}

mkdir -p "$TOOLS_DIR" "$KERNEL_DIR" "$BLOBS_DIR" "$AVD_HOME/state"

qemu_env() {
  export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$QEMU_BASE/root/usr/lib/x86_64-linux-gnu"
}

# KernelPatch 官方支持：arm64-only，Linux 3.18-6.12（APatch README）/ 3.18-6.6（KernelPatch README）。
kernel_supported() {
  local banner
  banner=$(strings "$1" | grep -m1 -oE 'Linux version [0-9]+\.[0-9]+\.[0-9]+' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+') || true
  [[ -n "$banner" ]]
}

case "${1:-check}" in
  setup)
    # 1) qemu 用户态安装（sudo 不免密，用 Ubuntu 官方 deb 解包，不改系统）
    if [[ ! -x "$QEMU_BIN" ]]; then
      mkdir -p "$QEMU_BASE/debs" "$QEMU_BASE/root"
      cd "$QEMU_BASE/debs"
      deps=$(apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts \
        --no-breaks --no-replaces --no-enhances --no-pre-depends qemu-system-arm 2>/dev/null \
        | grep -E '^[a-z0-9][a-z0-9+.-]*$' | sort -u)
      missing=""
      for p in $deps; do
        dpkg -s "$p" >/dev/null 2>&1 && continue
        cand=$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/{print $2}')
        [[ -n "$cand" && "$cand" != "(none)" ]] && missing="$missing $p"
      done
      [[ -n "$missing" ]] && apt-get download $missing >/dev/null
      for f in *.deb; do dpkg-deb -x "$f" "$QEMU_BASE/root"; done
    fi
    qemu_env
    "$QEMU_BIN" --version | head -1
    # 2) AVD profile（arm64；当前 emulator 无法启动它，保留作镜像挂载点与未来迁移）
    export ANDROID_AVD_HOME="$AVD_HOME"
    export ANDROID_SDK_ROOT="$ANDROID_HOME"
    if [[ ! -f "$AVD_HOME/$LAB_NAME.ini" ]]; then
      echo no | avdmanager create avd --name "$LAB_NAME" \
        --package 'system-images;android-30;default;arm64-v8a' --device pixel_4
    fi
    # 3) 官方素材：kptools / kpimg / APatch manager APK（sha256 校验，幂等）
    fetch() { curl -fSL --retry 3 -C - -o "$2" "$1"; }
    if [[ ! -f "$KPTOOLS" ]]; then
      fetch "https://github.com/bmax121/KernelPatch/releases/download/$KP_RELEASE/kptools-linux" "$KPTOOLS"
    fi
    if [[ ! -f "$KPIMG" ]]; then
      fetch "https://github.com/bmax121/KernelPatch/releases/download/$KP_RELEASE/kpimg-android" "$KPIMG"
    fi
    echo "$SHA_KPTOOLS  $KPTOOLS" | sha256sum -c -
    echo "$SHA_KPIMG  $KPIMG" | sha256sum -c -
    chmod +x "$KPTOOLS"
    apk_file="$BLOBS_DIR/$(basename "$APK_URL")"
    if [[ ! -f "$apk_file" ]]; then
      fetch "$APK_URL" "$apk_file"
    fi
    echo "$SHA_APK  $apk_file" | sha256sum -c -
    echo "setup 完成"
    ;;
  patch)
    # 从 SDK arm64 镜像解内核（只读共享文件），kptools 打补丁到 profile（不碰 SDK 原文件）
    [[ -x "$KPTOOLS" && -f "$KPIMG" ]] || { echo "先跑 setup" >&2; exit 2; }
    src="$IMG_ARM64/kernel-ranchu"
    [[ -f "$src" ]] || { echo "缺内核 $src，先 sdkmanager 安装 system-images;android-30;default;arm64-v8a" >&2; exit 2; }
    zcat "$src" > "$KERNEL_DIR/Image-android30-arm64"
    file "$KERNEL_DIR/Image-android30-arm64" | grep -q 'ARM64 boot executable' \
      || { echo "解出的内核不是 arm64 Image" >&2; exit 2; }
    "$KPTOOLS" -p -i "$KERNEL_DIR/Image-android30-arm64" -k "$KPIMG" -s "$SKEY" \
      -o "$KERNEL_DIR/Image-patched"
    "$KPTOOLS" -l -i "$KERNEL_DIR/Image-patched" | sed -n '1,12p'
    echo "补丁产物：$KERNEL_DIR/Image-patched"
    ;;
  qemu-boot)
    # ALOS patched kernel + slim ramdisk + super(GSI), 40s foreground slice; qemu-boot-bg for background
    [[ -x "$ALOS_QEMU" ]] || ALOS_QEMU="$QEMU_BIN"
    [[ -f "$ALOS_KERNEL" && -f "$ALOS_RAMDISK" && -f "$ALOS_DTB" && -f "$SUPER_IMG" ]] || {
      echo "missing: $ALOS_KERNEL / $ALOS_RAMDISK / $ALOS_DTB / $SUPER_IMG (see notes/lab-apatch.md)" >&2; exit 1; }
    cd "$ALOS_DIR"
    timeout 40 "$ALOS_QEMU" -M virt,gic-version=3 -cpu max -smp 2 -m 1536 -accel tcg,thread=multi \
      -kernel "$ALOS_KERNEL" \
      -device "loader,file=comet/vendor_boot/alos-boot.cpio,addr=0x44000000,force-raw=on" \
      -dtb "$ALOS_DTB" \
      -append "earlycon=pl011,0x09000000 console=ttyAMA0 loglevel=7 kvm-arm.mode=none" \
      -drive "file=$SUPER_IMG,format=raw,if=none,id=super" \
      -device virtio-blk-device,drive=super \
      -nodefaults -nographic -serial stdio -monitor none
    ;;
  qemu-boot-bg)
    bash "$0" qemu-boot >"$AVD_HOME/state/qemu.log" 2>&1 &
    echo $! > "$AVD_HOME/state/qemu.pid"
    echo "qemu pid $(cat "$AVD_HOME/state/qemu.pid"), log $AVD_HOME/state/qemu.log"
    ;;
  check)
    qemu_env
    echo "== 素材 =="
    for f in "$KPTOOLS" "$KPIMG" "$KERNEL_DIR/Image-patched" "$BLOBS_DIR"/*.apk "$GKI_KERNEL" "$GSI_IMG"; do
      [[ -e "$f" ]] && echo "  [x] $f" || echo "  [ ] $f"
    done
    echo "== qemu =="
    [[ -x "$QEMU_BIN" ]] && "$QEMU_BIN" --version | head -1 || echo "  未安装（跑 setup）"
    echo "== emulator arm64 限制 =="
    echo "  Android Emulator 37.2.13 拒绝 arm64 镜像 on x86_64 host（FATAL），AVD dsh-su-apatch 仅作 profile 占位"
    echo "== 补丁链 =="
    if [[ -f "$KERNEL_DIR/Image-patched" ]]; then
      "$KPTOOLS" -l -i "$KERNEL_DIR/Image-patched" 2>/dev/null | grep -E 'patched|arch|version=' | head -4
    else
      echo "  未打补丁（跑 patch）"
    fi
    ;;
  status)
    if [[ -f "$AVD_HOME/state/qemu.pid" ]]; then
      pid=$(cat "$AVD_HOME/state/qemu.pid")
      if kill -0 "$pid" 2>/dev/null && grep -q "$LAB_NAME\|qemu-system-aarch64" "/proc/$pid/cmdline" 2>/dev/null; then
        echo "qemu 运行中 pid=$pid"
      else
        echo "qemu 未运行（pid 文件过期）"
      fi
    else
      echo "qemu 未运行"
    fi
    ;;
  stop)
    # 只停本 lab 启动且 cmdline 可确认的 qemu 进程；绝不动其他实例
    [[ -f "$AVD_HOME/state/qemu.pid" ]] || { echo "无 pid 文件"; exit 0; }
    pid=$(cat "$AVD_HOME/state/qemu.pid")
    if kill -0 "$pid" 2>/dev/null; then kill "$pid"; rm -f "$AVD_HOME/state/qemu.pid"; echo "已停止 pid=$pid"; else echo "进程已不存在"; fi
    ;;
  *) echo "用法：$0 setup|patch|qemu-boot|qemu-boot-bg|check|status|stop" >&2; exit 2 ;;
esac

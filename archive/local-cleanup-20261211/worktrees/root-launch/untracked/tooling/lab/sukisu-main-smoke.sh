#!/usr/bin/env bash
set -euo pipefail
ADB=/home/rakan/dev/android-sdk/platform-tools/adb
SERIAL=emulator-5586
PKG=io.github.rakanrkk.dsh_su
APK=/home/rakan/projects/dsh-Su-worktrees/root-launch/app/build/lab-artifacts/dsh-su-x64-debug-11031041-e7b77e663e57f4b6f97902662049d3154fb26449f62dad54cd03b48811ba3fc5.apk
EXPECTED=e7b77e663e57f4b6f97902662049d3154fb26449f62dad54cd03b48811ba3fc5
if [[ "${1:-}" == "--wait" ]]; then
  LAST_SIZE=$("$ADB" -s "$SERIAL" shell run-as "$PKG" wc -c files/runtime/logs/dsh.log | awk '{print $1}')
  for attempt in {1..10}; do
    sleep 5
    CURRENT_SIZE=$("$ADB" -s "$SERIAL" shell run-as "$PKG" wc -c files/runtime/logs/dsh.log | awk '{print $1}')
    if [[ "$CURRENT_SIZE" =~ ^[0-9]+$ && "$LAST_SIZE" =~ ^[0-9]+$ ]] && (( CURRENT_SIZE > LAST_SIZE )); then
      DELTA=$("$ADB" -s "$SERIAL" shell run-as "$PKG" cat files/runtime/logs/dsh.log | tail -c +$((LAST_SIZE + 1)) | grep -aEi 'ready|error|fail|port|runc|start' | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true)
      if [[ -n "$DELTA" ]]; then printf '%s\\n' "$DELTA"; fi
      if printf '%s' "$DELTA" | grep -qi ready; then break; fi
    fi
    LAST_SIZE=$CURRENT_SIZE
  done
  exit 0
fi
if [[ "${1:-}" == "--density" ]]; then
  "$ADB" -s "$SERIAL" shell wm density "$2"
  exit 0
fi
if [[ "${1:-}" == "--swipe" ]]; then
  "$ADB" -s "$SERIAL" shell input swipe "$2" "$3" "$4" "$5" 500
  exit 0
fi
if [[ "${1:-}" == "--tap" ]]; then
  "$ADB" -s "$SERIAL" shell input tap "$2" "$3"
  exit 0
fi
if [[ "${1:-}" == "--logtail" ]]; then
  "$ADB" -s "$SERIAL" shell run-as "$PKG" cat files/runtime/logs/dsh.log 2>/dev/null | tail -n "${2:-30}" | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  exit 0
fi
if [[ "${1:-}" == "--rawui" ]]; then
  "$ADB" -s "$SERIAL" shell uiautomator dump /sdcard/suki-main-ui.xml >/dev/null
  "$ADB" -s "$SERIAL" shell cat /sdcard/suki-main-ui.xml | python3 -c 'import sys,re,xml.etree.ElementTree as E; root=E.fromstring(sys.stdin.read()); [(lambda c,cl,b,ch: print("class="+cl+" checkable="+c+" checked="+ch+" bounds="+b))(n.attrib.get("checkable","false"),n.attrib.get("class",""),n.attrib.get("bounds",""),n.attrib.get("checked","false")) for n in root.iter("node") if n.attrib.get("checkable")=="true" or re.search(r"Switch|Button",n.attrib.get("class",""))]'
  "$ADB" -s "$SERIAL" shell rm -f /sdcard/suki-main-ui.xml
  exit 0
fi
if [[ "${1:-}" == "--extractwait" ]]; then
  TARGET_KERNEL=164481872
  TARGET_ISOLATE=11647016
  for i in $(seq 1 40); do
    sleep 6
    OUT=$("$ADB" -s "$SERIAL" shell run-as "$PKG" ls -la app_flutter/flutter_assets 2>/dev/null | tr -d '\r')
    K=$(printf '%s' "$OUT" | awk '/kernel_blob.bin/ {print $5}')
    I=$(printf '%s' "$OUT" | awk '/isolate_snapshot_data/ {print $5}')
    echo "check_$i kernel=${K:-absent} isolate=${I:-absent}"
    if [[ "$K" == "$TARGET_KERNEL" && "$I" == "$TARGET_ISOLATE" ]]; then echo 'extraction complete'; break; fi
  done
  exit 0
fi
if [[ "${1:-}" == "--flutterlog" ]]; then
  APPPID=$("$ADB" -s "$SERIAL" shell pidof "$PKG" | tr -d '\r' | awk '{print $1}')
  echo "app_pid=$APPPID"
  "$ADB" -s "$SERIAL" logcat -d --pid="$APPPID" -t 3000 2>/dev/null | grep -aE 'flutter|Flutter|Dart|dsh-runtime|RootService|libsu|superuser' | tail -n 80 | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  exit 0
fi
if [[ "${1:-}" == "--applog" ]]; then
  APPPID=$("$ADB" -s "$SERIAL" shell pidof "$PKG" | tr -d '\r' | awk '{print $1}')
  echo "app_pid=$APPPID"
  "$ADB" -s "$SERIAL" logcat -d --pid="$APPPID" -t 400 2>/dev/null | tail -n 60 | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  exit 0
fi
if [[ "${1:-}" == "--shot" ]]; then
  mkdir -p /home/rakan/dev/avd/lab-shots
  NAME="suki-shot-$(date -u +%H%M%S).png"
  "$ADB" -s "$SERIAL" shell screencap -p /sdcard/suki-shot.png
  "$ADB" -s "$SERIAL" pull /sdcard/suki-shot.png "/home/rakan/dev/avd/lab-shots/$NAME" >/dev/null
  "$ADB" -s "$SERIAL" shell rm -f /sdcard/suki-shot.png
  echo "/home/rakan/dev/avd/lab-shots/$NAME"
  exit 0
fi
if [[ "${1:-}" == "--ui" ]]; then
  "$ADB" -s "$SERIAL" shell wm size
  "$ADB" -s "$SERIAL" shell wm density
  "$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
  "$ADB" -s "$SERIAL" shell settings put secure enabled_accessibility_services com.android.uiautomator/.ForegroundService 2>/dev/null || true
  "$ADB" -s "$SERIAL" shell settings put secure accessibility_enabled 1 2>/dev/null || true
  sleep 2
  "$ADB" -s "$SERIAL" shell uiautomator dump /sdcard/suki-main-ui.xml
  "$ADB" -s "$SERIAL" shell cat /sdcard/suki-main-ui.xml | python3 -c 'import re,sys,xml.etree.ElementTree as E; root=E.fromstring(sys.stdin.read()); [(lambda t,d,b: print("text="+scrub(t)+" desc="+scrub(d)+" bounds="+b))(n.attrib.get("text",""),n.attrib.get("content-desc",""),n.attrib.get("bounds","")) for n in root.iter("node") if n.attrib.get("clickable")=="true" or n.attrib.get("text") or n.attrib.get("content-desc") for scrub in [lambda s: "[REDACTED]" if re.search(r"(?i)token|password|secret|credential",s) or len(s)>60 or re.search(r"[A-Fa-f0-9]{32,}",s) else s]]'
  "$ADB" -s "$SERIAL" shell rm -f /sdcard/suki-main-ui.xml
  exit 0
fi
if [[ "${1:-}" == "--direct-main" ]]; then
  "$ADB" -s "$SERIAL" shell am start -W -n "$PKG/io.github.ccch1mneyyy.dsh_app.MainActivity"
  "$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
  sleep 5
  "$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
  "$ADB" -s "$SERIAL" shell dumpsys activity services "$PKG" | awk '/ServiceRecord|app=ProcessRecord/ {print}'
  exit 0
fi
if [[ "${1:-}" == "--main" ]]; then
  COMPONENT=$("$ADB" -s "$SERIAL" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG" | tr -d '\r' | tail -n 1)
  "$ADB" -s "$SERIAL" shell am start -W -n "$COMPONENT"
  sleep 4
  "$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
  "$ADB" -s "$SERIAL" shell uiautomator dump /sdcard/suki-main-ui.xml >/dev/null
  "$ADB" -s "$SERIAL" shell cat /sdcard/suki-main-ui.xml | python3 -c 'import re,sys,xml.etree.ElementTree as E; root=E.fromstring(sys.stdin.read()); [(lambda t,d,b: print("text="+scrub(t)+" desc="+scrub(d)+" bounds="+b))(n.attrib.get("text",""),n.attrib.get("content-desc",""),n.attrib.get("bounds","")) for n in root.iter("node") if n.attrib.get("clickable")=="true" or n.attrib.get("text") or n.attrib.get("content-desc") for scrub in [lambda s: "[REDACTED]" if re.search(r"(?i)token|password|secret|credential",s) or len(s)>60 or re.search(r"[A-Fa-f0-9]{32,}",s) else s]]'
  "$ADB" -s "$SERIAL" shell rm -f /sdcard/suki-main-ui.xml
  exit 0
fi
if [[ "${1:-}" == "--gpuinfo" ]]; then
  "$ADB" -s "$SERIAL" shell getprop | grep -aiE 'vulkan|gles' | head -n 8
  "$ADB" -s "$SERIAL" shell dumpsys SurfaceFlinger 2>/dev/null | grep -aiE 'GLES:|vulkan' | head -n 6
  exit 0
fi
if [[ "${1:-}" == "--bootwait" ]]; then
  "$ADB" -s "$SERIAL" wait-for-device
  B=
  for i in $(seq 1 120); do
    B=$("$ADB" -s "$SERIAL" shell getprop sys.boot_completed | tr -d '\r')
    if [[ "$B" == 1 ]]; then echo "boot_completed after $((i*2))s"; break; fi
    sleep 2
  done
  if [[ "$B" != 1 ]]; then echo 'ERROR: boot not completed in time'; exit 1; fi
  printf 'avd_name='; "$ADB" -s "$SERIAL" emu avd name | head -n 1
  "$ADB" -s "$SERIAL" get-state
  exit 0
fi
if [[ "${1:-}" == "--auditpm" ]]; then
  printf '%s\\n' '=== bootreason ==='
  "$ADB" -s "$SERIAL" shell getprop | grep -aiE 'bootreason|boot_completed' || true
  printf '%s\\n' '=== PM deletion and parse evidence ==='
  "$ADB" -s "$SERIAL" logcat -d -b main,system 2>/dev/null | grep -aiE 'PackageManager|dsh_su|EOCD|corrupt|parse' | tail -n 60 | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  printf '%s\\n' '=== kernel fs errors ==='
  "$ADB" -s "$SERIAL" shell dmesg 2>/dev/null | grep -aiE 'ext4|f2fs|corrupt|I/O error|EOCD' | tail -n 40 || true
  printf '%s\\n' '=== dmesg readability and PM scan lines ==='
  "$ADB" -s "$SERIAL" shell dmesg 2>&1 | head -c 120
  printf '%s\\n' ''
  "$ADB" -s "$SERIAL" logcat -d -b all 2>/dev/null | grep -ac 'dsh_su' || true
  "$ADB" -s "$SERIAL" logcat -d -b all 2>/dev/null | grep -aiE 'PackageManager' | tail -n 30 | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  exit 0
fi
if [[ "${1:-}" == "--postboot" ]]; then
  printf '%s\\n' '=== selected AVD and boot ==='
  "$ADB" -s "$SERIAL" emu avd name | head -n 1
  "$ADB" -s "$SERIAL" shell getprop sys.boot_completed
  "$ADB" -s "$SERIAL" shell getprop ro.build.fingerprint
  "$ADB" -s "$SERIAL" shell wm size
  "$ADB" -s "$SERIAL" shell wm density
  printf '%s\\n' '=== target package ==='
  "$ADB" -s "$SERIAL" shell pm path "$PKG"
  "$ADB" -s "$SERIAL" shell pm list packages -U "$PKG"
  exit 0
fi
if [[ "${1:-}" == "--host" ]]; then
  printf '%s\\n' '=== 5037 owner ==='
  ss -ltnp | awk '/:5037 / {print}'
  PID=$(ss -ltnp | awk '/:5037 / {if (match($0,/pid=[0-9]+/)) {print substr($0,RSTART+4,RLENGTH-4); exit}}')
  test -n "$PID"
  readlink "/proc/$PID/exe"
  printf '%s\\n' '=== 5586 qemu listeners ==='
  ss -ltnp | awk '/:5586 |:5587 / {print}'
  printf '%s\\n' '=== selected serial state ==='
  "$ADB" -s "$SERIAL" get-state || true
  exit 0
fi
if [[ "${1:-}" == "--diag" ]]; then
  printf '%s\\n' '=== foreground and app processes ==='
  "$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
  "$ADB" -s "$SERIAL" shell pidof "$PKG" || true
  printf '%s\\n' '=== filtered logcat, secrets redacted ==='
  "$ADB" -s "$SERIAL" logcat -d -t 400 | grep -aEi 'io.github.rakanrkk.dsh_su|io.github.ccch1mneyyy.dsh_app|AndroidRuntime|FATAL EXCEPTION|DshService|runc|Force finishing|has died|Process .*died|Exception|Fatal signal|am_crash' | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  printf '%s\\n' '=== filtered runtime log ==='
  "$ADB" -s "$SERIAL" shell run-as "$PKG" cat files/runtime/logs/dsh.log | tail -n 80 | grep -aEi 'ready|error|fail|port|runc|start' | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
  exit 0
fi
printf '%s\\n' '=== 5037 listener ==='
ss -ltnp | awk '/:5037 / {print}'
PID=$(ss -ltnp | awk '/:5037 / {if (match($0,/pid=[0-9]+/)) {print substr($0,RSTART+4,RLENGTH-4); exit}}')
test -n "$PID"
printf 'listener_exe='; readlink "/proc/$PID/exe"
printf '%s\n' '=== 5586 identity ==='
test "$("$ADB" -s "$SERIAL" get-state)" = device
printf 'avd_name='; "$ADB" -s "$SERIAL" emu avd name | head -n 1
printf 'fingerprint='; "$ADB" -s "$SERIAL" shell getprop ro.build.fingerprint
printf '%s\n' '=== immutable artifact ==='
ACTUAL=$(sha256sum "$APK" | awk '{print $1}')
test "$ACTUAL" = "$EXPECTED"
printf 'apk_sha256=%s\n' "$ACTUAL"
printf '%s\n' 'APK signer will be checked by package manager during update install'
printf '%s\n' '=== installed package before ==='
"$ADB" -s "$SERIAL" shell dumpsys package "$PKG" | awk '/userId=|versionCode=/ {print; if (++n == 2) exit}'
printf '%s\n' '=== existing app paths ==='
"$ADB" -s "$SERIAL" shell run-as "$PKG" ls -ld files/runc/runc files/root-runtime-lab/runc.amd64 files/runtime/rootfs files/runtime/logs/dsh.log || true
printf '%s\n' '=== install without streaming ==='
"$ADB" -s "$SERIAL" install --no-streaming -r "$APK"
printf '%s\n' '=== installed identity and APK hash ==='
"$ADB" -s "$SERIAL" shell dumpsys package "$PKG" | awk '/userId=|versionCode=/ {print; if (++n == 2) exit}'
"$ADB" -s "$SERIAL" shell pm path "$PKG" | while IFS= read -r p; do "$ADB" -s "$SERIAL" shell sha256sum "${p#package:}"; done
printf '%s\n' '=== preserve validated runtime assets ==='
"$ADB" -s "$SERIAL" shell run-as "$PKG" ls -ld files/runc/runc files/runtime/rootfs
printf '%s\n' '=== resolve and launch normal launcher activity ==='
"$ADB" -s "$SERIAL" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG"
COMPONENT=$("$ADB" -s "$SERIAL" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG" | tr -d '\r' | tail -n 1)
test -n "$COMPONENT"
"$ADB" -s "$SERIAL" shell am start -W -n "$COMPONENT"
printf '%s\n' '=== foreground activity ==='
"$ADB" -s "$SERIAL" shell dumpsys activity activities | awk '/mResumedActivity|topResumedActivity/ {print}'
printf '%s\n' '=== current DSH log, secrets redacted ==='
"$ADB" -s "$SERIAL" shell run-as "$PKG" cat files/runtime/logs/dsh.log | tail -n 120 | grep -aEi 'ready|error|fail|port|runc|start' | sed -E 's/(token|authorization|bearer|secret)([=: ]+)[^ ,;]*/\\1\\2[REDACTED]/Ig; s/[A-Za-z0-9_-]{20,}/[REDACTED_VALUE]/g' || true
printf '%s\n' '=== runtime and container artifacts ==='
"$ADB" -s "$SERIAL" shell run-as "$PKG" ls -ld files/runc/runc files/root-runtime-lab/runc.amd64 files/runtime/rootfs || true

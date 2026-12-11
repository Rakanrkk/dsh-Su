# Magisk App UID probe on 5580

Device: emulator-5580, Magisk v31.1 (31100), SELinux Enforcing.
APK: app-x64-debug.apk, SHA256 71e4516f9e0ccea882a88d462e97dfb4e90a9eb3bd147057f188e7e69c688177, package io.github.rakanrkk.dsh_su, UID 10151.
Activity: io.github.ccch1mneyyy.dsh_app.diagnostics.RootShellProbeActivity (tag DshRootAppProbe).

## Fixed probe result (default path)

App calls ProcessBuilder("/system/bin/su", "-c", "id"). On this x86_64 AVD that path does not exist.

text
PROBE_START=true
APP_PACKAGE=io.github.rakanrkk.dsh_su
APP_UID=10151
SELINUX_CURRENT=u:r:untrusted_app_27:s0:c151,c256,c512,c768
SELINUX_ENFORCING=READ_ERROR:FileNotFoundException
SU=/system/bin/su
MODE=COMMAND COMMAND=id
RESULT=START_ERROR
EXCEPTION=java.io.IOException
MESSAGE=Cannot run program "/system/bin/su": error=2, No such file or directory
PROBE_DONE=true


## Path inventory

text
/system/bin/su        ENOENT
/system/xbin/su       -rwsr-x--- root:shell (AOSP su, not Magisk)
/data/adb/magisk/su   ENOENT
/sbin/su              ENOENT
/debug_ramdisk/su     -> ./magisk (lrwxrwxrwx root:root)


## App UID 10151 direct call through Magisk su

sh
adb shell run-as io.github.rakanrkk.dsh_su sh -c "/debug_ramdisk/su -c id"


text
uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0


Magisk authorization for UID 10151 is in place; the shell-level fixed probe failure is a literal-path mismatch, not an authorization failure.

## Conclusion for framework matrix

- Magisk on this AVD exposes su at /debug_ramdisk/su. An app must resolve that path (or accept DSH_SU_PATH) to use it; /system/bin/su does not exist on x86_64 emulator builds.
- Same APK on SukiSU 5586 already passes at /system/bin/su because SukiSU overlays it; framework su-entry resolution must be per-framework and per-device, confirming the SuInvocation mode-selection need.
- Root context returned by Magisk: u:r:magisk:s0. Real-device Magisk normally mounts a system overlay so /system/bin/su exists; emulator ramdisk path is a lab-environment detail, not a Magisk product gap.
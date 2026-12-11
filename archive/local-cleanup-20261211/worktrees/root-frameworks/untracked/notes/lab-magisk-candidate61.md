# lab-magisk-candidate61 (emulator-5580, VC11031061 RootLaunch bc207)

## Install (2026-11-03 17:35-17:38)

Artifact verified before install: file SHA256 0807400270f163a075ebab01be201b530b1b30bb253e36b3ac81402f406df26c, debug cert abecaedc407b21b56da2cee26a6802a506da1bc9ad296c0e461d2da279b72026 (same as prior debug), pkg io.github.rakanrkk.dsh_su VC 11031061 versionName 1.0.9-internal.3, debuggable.

Upgrade path: am force-stop, no owned cgroup residue found under /sys/fs/cgroup/uid_10154 or /acct/uid_10154, then `adb install --no-streaming -r`. No uninstall/clear. UID 10154 preserved (policy table unchanged), Magisk settings root_access=3 preserved. On-device base.apk sha256 matches the file exactly (/data/app/~~pbZNafKctI-ZJiw5PNpCEA==/...). s1 script: /home/rakan/dev/avd/tasks/magisk61-cli/s1-preinstall.sh.

## Fresh Main EngineStart (17:40)

Fresh launch auto-enters engine start ("Starting engine..." in UI; onboarding already done, no manual tap needed for this build). Flutter Impeller opt-out warning confirmed (Skia fallback), SDK 37.2.12 + lavapipe host flags untouched. App PID 5053, UID 10154.

## RootReady evidence chain (17:40:15-17:40:21)

actualApp candidate selection from DshRuncClient in the real App process (PID 5053, logcat):
- `default root shell status=0; trying absolute su candidates`
- `root shell candidate failed path=/system/bin/su error=NoShellException`
- `root shell candidate selected path=/debug_ramdisk/su status=1`

Process table (root where required):
- io.github.rakanrkk.dsh_su:root:0 PID 5165, UID 0 (rootService, launched via su -c CLASSPATH=base.apk app_process PrivilegedDisplayMain)
- runc PID 5192, UID 0: /data/user/0/io.github.rakanrkk.dsh_su/files/runc/runc --root .../root-runtime-lab/runc-state run --bundle .../root-runtime-lab/bundle --no-new-keyring dsh-e7d49cb7-54e
- node PID 5220, UID 0, --port 3080

Listener: 127.0.0.1:3080 LISTEN. Current CID: dsh-e7d49cb7-54e; node cgroup 0::/dsh-e7d49cb7-54e (v2). dsh.log: `DSH is listening at http://127.0.0.1:3080`, `startup: app 1642 ms, prepare 886 ms, dsh 6869 ms`, token redacted in log.

Non-evidence noise, not part of RootReady claim: su AVC denied {search} name="tests" (shell_test_data_file) from App domain during candidate probing; runc execute AVC granted lines. Magisk policy 10154=2 rechecked after start.

Screens: screens/main-fresh61.png (Starting engine...), screens/main-rootready61.png. Logcat full: logs/logcat-full.log.

## Normal stop via FGS notification (17:46)

Stop entry point: FGS notification id=3080 ("DSH Go / Local DSH is running") carries a single action "Stop" (startService PendingIntent). UI drawer/host panel/settings have no engine stop control in this build; shade is the App-native stop path. Button bounds [112,779][231,875] (helper s15b extracts it from the shade dump).

After tap: root:0 / runc / node all gone within 6s, only App main process remains; 127.0.0.1:3080 no longer listening; dsh.log `runc exited with code 137` + `DSH exited with code 137`; FGS notification removed (only channel definition left). Full teardown, no residue. Script s13.

## Normal start (17:50)

force-stop + fresh am start auto-triggers EngineStart again (no manual tap needed). RootReady reached again: app 5840 / root:0 5918 / runc 5938 / node 5963, 3080 LISTEN, dsh.log `DSH is listening`, startup dsh 4664 ms. Candidate selection repeats identically every start (`/system/bin/su` NoShellException -> `/debug_ramdisk/su` selected). Script s14.

## Cancel mid-start / no lateNode (17:53-17:55)

Two rounds, both stopping via shade Stop during/right after the startup window:

1. s15: tap at ~t+10s (5s after listening): teardown clean (runc/DSH 137), 25s later no runc/node, no 3080.
2. s16: tap at 17:55:21.2 vs listening 17:55:21.6 (stop lands within 0.4s before listening): engine listened for ~640ms then `runc exited with code 137`/`DSH exited with code 137`; t+4s stopped-clean, t+25s no-late-node and no-late-3080. Startup cancel path leaves no late node.

Conclusion: cancel/stop during startup is clean, no late node resurrection. Magisk daemon com.topjohnwu.magisk:root:0 (PID 2462) is unrelated and untouched.

## End state (note time)

App installed VC11031061 UID 10154, main process alive, engine Stopped after s16 cancel test. Magisk policy 10154=2, root_access=3. Host unit dsh-su-lab-magisk2.service untouched throughout (SDK 37.2.12 + lavapipe, no host exit). Scripts: /home/rakan/dev/avd/tasks/magisk61-cli/s1..s16; evidence in logs/ and screens/ of that dir.

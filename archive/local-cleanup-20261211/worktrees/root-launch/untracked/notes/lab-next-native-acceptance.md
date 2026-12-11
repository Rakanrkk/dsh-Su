# Next 5584 native acceptance（2026-11-03）

## 环境

- WSL Ubuntu-24.04，AVD `dsh-su-next-api36`，serial `emulator-5584`。
- 模拟器 binary：`/home/rakan/dev/android-emulators/37.2.12/emulator/emulator`（build 16428233），SHA256 `27e9a8cbd545529ba2c1aca973e5bc060f50b36a68d2c03296b0162291a16b83`。
- 实际 renderer：SwiftShader GLES 3.0（非 lavapipe）。
- 共享 ADB 5037 未重启；所有命令显式 `-s emulator-5584`。
- profile 备份：`/home/rakan/dev/avd/lab-state/backups/next-config-before-37212-20261103T051215Z`（含 MANIFEST.sha256）。
- 坏盘隔离目录 `/home/rakan/dev/avd/lab-state/backups/next-corrupt-20261103T-corrupt/` 未触碰。
- qcow2 全链 `qemu-img check` 无错误（userdata-qemu.img 6MiB backing + userdata-qemu.img.qcow2 2.12GiB overlay），未重建。

## Launcher 修复

- 原因：launcher 未导出 `ANDROID_SDK_ROOT`，37.2.12 侧装目录推断不出 SDK root，FATAL `Cannot find AVD system path`。
- 修复：setsid + sg kvm 启动，显式 `ANDROID_AVD_HOME=/home/rakan/dev/avd`、`ANDROID_HOME=/home/rakan/dev/android-sdk`、`ANDROID_SDK_ROOT=/home/rakan/dev/android-sdk`，其余参数保留。
- 当前运行 PID 1158055（见 `/home/rakan/dev/avd/tasks/next-app/next-clean-start.state`）。

## Release 候选验收（VC11031050）

- APK：`/home/rakan/projects/dsh-Su-worktrees/root-launch/app/build/lab-artifacts/dsh-su-x64release-vc11031050-4eecd761cef516dcd5c3983dc5ef8f605289b0db4b1c7cf749e86366554b5a3a.apk`
- SHA256：`4eecd761cef516dcd5c3983dc5ef8f605289b0db4b1c7cf749e86366554b5a3a`
- 安装：`adb install --no-streaming`，Success；UID `10152`。
- 旧 e7b：force-stop 后 owned cgroup 全退、3080 停止监听，`adb uninstall`（不带 -k）Success。
- KSU profile：`stored=true allow_su=true use_default=true` fullroot（无手填 caps/context/individualns）。
- 首启：Main 第一帧 910ms；runtime unpack 10s；未授权时 `runc bind failed: no root shell`。
- 授权后：app PID 18267，root `:root:0` PID 18340，3080 监听 PID 18377，cgroup `dsh-8dfbdc45-838`。
- Stop/Restart：force-stop → cgroup 清空、3080 停止监听；relaunch → app PID 18712，root PID 18768，3080 监听 PID 18804，cgroup `dsh-efaaa55e-963`。
- dsh.log 两次成功 `DSH is listening at http://127.0.0.1:3080`。

## 已知边界

- UI automator dump：Flutter release AOT accessibility text 全部 empty，只有 bounds；Continue 按钮 bounds `48,921-672,1061`，点击后 XML 无变化，但 root/runtime 侧生命周期全部正常。
- Profile 安装失败一轮原因是 `ksud profile set` JSON 缺 root 必填字段，已按最小 required 字段补齐，不属于 app 缺陷。

## Release candidate VC11031062 (2026-11-03)

### Environment

- AVD `dsh-su-next-api36`, API 36, Android Emulator 37.2.12, SwiftShader GLES 3.0. AVD data is `/home/rakan/dev/avd/profiles/next.avd`; qcow2 overlay has 6 GiB virtual size and was 3.13 GiB on disk before boot, backed by a 6.06 MiB qcow2 base. No wipe, rebuild, or data-directory replacement was performed.
- Console port is 5584; the verified ADB endpoint is `127.0.0.1:5585`. The initial emulator log reported `ERROR | Unable to connect to adb daemon on port: 5037`; no shared-server restart was attempted. The owner-mapped endpoint remained usable. Final `sys.boot_completed=1`, SDK 36; the VM remains running with the DSH engine stopped.
- While the VM was running, a final `qemu-img info` on the overlay returned `Failed to get shared "write" lock`; the backing image remained readable. The overlay was not opened with lock bypass.

### Package and Main

- Installed `dsh-su-x86_64-release-vc11031062-1.0.9-internal.4-e1665783a6b21a8aae34629a29d2a97c26826a0e7ac0f89778d85bef10da374c.apk` with `adb install -r --no-streaming`; result `Success`. Device package version is VC11031062 / `1.0.9-internal.4`, UID 10152. APK SHA-256: `e1665783a6b21a8aae34629a29d2a97c26826a0e7ac0f89778d85bef10da374c`.
- KernelSU Next manager remains v3.4.2 (`com.rifsxd.ksunext`, UID 10150). Read-only `ksud profile get io.github.rakanrkk.dsh_su` returned `stored=true`, `allow_su=true`, root UID/GID 0 and `use_default=true`; no custom caps or groups were set. App data and rootfs were preserved.
- First launch entered the existing onboarding flow. Phone Control was enabled for the requested apps/screen check; Android reports its notification and accessibility permissions On. File access, overlay access, cloud sign-in and API-key entry were skipped. One ordinary chat named `Local terminal verification session.` was created; the app displayed `No DeepSeek API key yet` after 0.3 sec. No model key was configured.

### Root and phone bridge

- Main engine UI reported `Running · 127.0.0.1:3080`; app log recorded `DSH is listening at http://127.0.0.1:3080`. App PID 7034 ran as UID 10152. Initial root cgroup `dsh-233b9769-d7b` held PIDs 9657 and 9688 as UID 0.
- After UI Start, fresh cgroup `dsh-98e76558-537` held PIDs 12759 and 12802 as UID 0. PID 12759's kernel executable link resolved to `/opt/node/bin/node`. `/proc/net/tcp` showed 127.0.0.1:3080 in LISTEN with a new socket inode.
- The actual guest relay `/opt/dsh-app/phone/relay.cjs` was invoked through the official MCP client 2.2.0 modules at `/opt/dsh/node_modules/@modelcontextprotocol/client/dist/index.mjs` and `stdio.mjs`, with absolute module URLs. The relay read its bridge configuration itself; configuration contents and token were not printed. `listTools` returned 13 tools. `apps` succeeded and listed 13 installed apps, including DSH SU and KernelSU-Next. `screen` succeeded with a 12-item summary for the current DSH chat; neither call returned an error or image payload.

### Native and PTY checks

- Android host PTY allocated as `/dev/pts/1`; `cmd`, `pm`, and `getprop` succeeded, SDK was 36, the manager package path resolved, DSH UID was 10152, and `/dev`, `/sys`, `/system`, `/apex` existed.
- In the app mount namespace, PTY allocated as `/dev/pts/1` with UID 0 (`u:r:ksu:s0`). `/dev`, `/sys`, `/system`, `/apex`, `cmd`, `pm`, and `getprop` were present; `getprop` returned SDK 36 and `cmd package path com.rifsxd.ksunext` succeeded. The final `pm list packages -U io.github.rakanrkk.dsh_su` command did not return within the 35-second limit and produced no result; it was not retried. The same package query succeeded in the Android host PTY.

### UI lifecycle

- Normal UI Stop removed the root cgroup and stopped the 3080 listener. Normal UI Start created the fresh UID-0 PIDs and cgroup above and restored the 3080 listener.
- After MCP and native checks, normal UI Stop was repeated. The engine screen showed `Stopped`; cgroup `dsh-98e76558-537` was removed and no 3080 LISTEN entry remained. The AVD stayed booted for follow-up work.
- Screenshot evidence is in `/home/rakan/dev/avd/tasks/next-app/`: `next62-20261103-main.png`, `next62-20261103-engine-logs.png`, `next62-20261103-engine-stopped.png`, and `next62-20261103-final-stopped.png`. The MCP client and native PTY command files are `next62-phonebridge-client.mjs` and `next62-native-pty.sh`.

### Guest DNS and HTTPS

- During a UI-started engine run, `/opt/node/bin/node` in the app mount namespace resolved `example.com` to two IPv4 records and `fetch("https://example.com/")` returned HTTP 200; the response body was not read and no credentials were sent.
- A final normal UI Stop removed cgroup `dsh-0838af46-8d6`; no 3080 LISTEN socket remained and `sys.boot_completed` stayed `1`. Final screen evidence: `/home/rakan/dev/avd/tasks/next-app/next62-20261103-final-stopped-after-network.png`. The one-shot check is `/home/rakan/dev/avd/tasks/next-app/next62-guest-network-check.mjs`.
## Candidate VC11031063 preparation

- Reusable NextVM state from the preceding run: AVD `dsh-su-next-api36`, API 36, Emulator 37.2.12 / SwiftShader GLES 3.0, data at `/home/rakan/dev/avd/profiles/next.avd`, console port 5584, mapped ADB endpoint `127.0.0.1:5585`. Last live check returned `sys.boot_completed=1`; the DSH engine was stopped and the AVD remained running. App UID is 10152, KernelSU Next manager is v3.4.2, full-default root profile is stored, and Phone Control permissions remain enabled.
- Wait for the builder's exact immutable x64 release path, SHA-256 and source commit. Install only that release with `adb install -r --no-streaming`; do not uninstall, clear app data, or substitute a debug build.
- Minimal sequence: verify installed VC and UID 10152 plus the existing KSU `allow_su/use_default` profile; launch from the product UI and capture Main RootReady with fresh app PID/UID, Root PID/UID 0, owned cgroup and 3080 listener; run the targeted rootfiles/privateIO read and the RootService cancellation/cleanup path; check Android host `cmd package path`, `pm path`, `getprop`, `/dev`, `/sys`, `/system`, `/apex`, PTY, guest DNS/HTTPS, and official MCP `listTools`/`apps`/`screen`; perform normal UI Stop and Start, verify the new cgroup/listener, then Stop once more and verify cleanup while leaving the AVD booted.
- If a `rootprivate0600` fixture is available, read it through Files UI and verify its source permission remains 0600. Use the mapped wrapper and explicit serial `127.0.0.1:5585` for every device command.
- Do not repeat the guest mount-namespace `pm list packages -U` call; it timed out once at 35 seconds. The Android host PTY package query succeeded; `cmd package path` and `pm path` are sufficient for package identity.
- Candidate 63 has not been installed or checked on the device yet.
## Release candidate VC11031063 (2026-11-04)

### Package and root startup

- APK `/home/rakan/projects/dsh-Su-worktrees/root-compat/app/build/lab-artifacts/dsh-su-x86_64-release-vc11031063-1.0.9-internal.5-84a26dee68cd2ffe1d6736172d797cab384ee604b59a84c8607c75fb2f04a269.apk` SHA-256 `84a26dee68cd2ffe1d6736172d797cab384ee604b59a84c8607c75fb2f04a269`; installed with `install -r --no-streaming`, result `Success`. Package VC11031063, UID 10152, existing KSU full-default grant retained.
- On the second ordinary UI Start, app PID 5015 remained UID 10152. PIDs 12776 and 12817 were UID 0, both `/opt/node/bin/node`, cgroup `dsh-3b68802e-a82`. These checks confirm a root-owned Node runtime and owned cgroup; a fresh screenshot of the engine RootReady panel was not captured.
- A previous ordinary UI Start was stopped with the engine in `Starting...`: the ACTION_STOP-during-STARTING path removed the cgroup and 3080 listener and returned the UI to Stopped. That is the confirmed cancellation path for this run.
- Screenshot `/home/rakan/dev/avd/tasks/next-app/next63-20261104-main-rootready.png` shows the DSH chat with the ordinary `Local terminal verification session.` and no model key. It does not show the engine RootReady panel.

### Blocked checks

- The notification shade had caused System UI ANR earlier in this run. A tap to reopen the app navigation did not complete; the bounded follow-up returned `error: device offline` from `/home/rakan/dev/avd/tasks/adb-service-recovery/adb-dsh -s 127.0.0.1:5585 get-state`. No further device command was issued after that result.
- Therefore release 63 MCP `listTools/apps/screen`, Android-host and in-container PTY/native checks, DNS/HTTPS, root-private Files Open/OpenWith/Share receipt, helper installation/cleanup, normal UI Stop after the current Start, and final Node/runc/cgroup/3080/bridge cleanup are not verified. The corrected FileReceiver SHA `f90ac495be960b089436526181b47291e471a3302ad3a1e6bc4bb8afa70d3053` was provided but was not installed.
- The AVD was not intentionally stopped. Resume only after the mapped serial returns online; the malformed old receiver SHA remains prohibited.

### 2026-11-04 mapped-device recovery attempt

- After the mapped ADB owner returned exclusive access, `get-state` reported `device`, `sys.boot_completed=1`, and SDK 36. `cmd package path io.github.rakanrkk.dsh_su` resolved the installed package.
- A normal launcher `monkey -p io.github.rakanrkk.dsh_su -c android.intent.category.LAUNCHER 1` returned `Events injected: 1`. The following bounded screenshot command timed out; the output file `/home/rakan/dev/avd/tasks/next-app/next63-20261104-resumed-main.png` is zero bytes. One subsequent `get-state` returned `error: device offline` and `pidof` returned `adb: device offline`.
- No MCP, native/PTY, crypto/random, DNS/HTTPS, or ordinary Stop commands ran after recovery. This transport transition is not counted as an app pass or failure. Device commands stopped at the first offline result.

## Release candidate VC11031064 upgrade slice (2026-11-04)

### Artifact, upgrade, and retained grant

- APK `/home/rakan/projects/dsh-Su-worktrees/root-autogrants-next/app/build/lab-artifacts/dsh-su-x86_64-release-vc11031064-1.0.9-internal.6-59e19d6686f1dea33fadda956ec31dab23ce7d859f9f8f97f112783d25667338.apk`; SHA-256 `59e19d6686f1dea33fadda956ec31dab23ce7d859f9f8f97f112783d25667338`. `apksigner verify --print-certs` reported SHA-256 cert `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`.
- Upgrade used `adb install -r --no-streaming`; result `Success`. `dumpsys package` reported versionCode 11031064, targetSdk 28. KSU `ksud profile get` still reports UID 10152, `stored=true`, `allow_su=true`, `use_default=true`, root UID/GID 0.

### Permission and power baseline

- Before upgrade, `POST_NOTIFICATIONS` and `RECORD_AUDIO` were `granted=true`. `enabled_accessibility_services` contained this app's `PhoneA11yService`; `accessibility_enabled=1`. `global always_finish_activities` was `null`.
- `REQUEST_INSTALL_PACKAGES` app-op had `No operations`, `Default mode: default`; the app did not appear in `dumpsys deviceidle whitelist` output.
- After upgrade, notification and microphone remained `granted=true`; KSU grant remained as above. No permission, app-op, settings, or Doze write was performed.

### Main UI and stop boundary

- The package launcher intent was injected successfully (`Events injected: 1`). The following bounded screenshot returned `error: closed` and produced an empty file. A single follow-up `get-state` returned `error: device offline`.
- Main screen visual readiness, ordinary engine Start, five-item auto-grant API readback, root UID/cgroup/3080, normal Stop, cleanup, and host stability were not verified. The read-only fixture `/home/rakan/dev/avd/tasks/grants-readback64/grants-readback64.jar` was not pushed or run. No further 5585 device command was issued after the offline result.

## Stock Settings control attempt, Emulator 37.2.13 (2026-11-04)

- Before launch, no Next QEMU process or 5584/5585 listener remained; the Next recovery units were inactive. The userdata overlay `/home/rakan/dev/avd/profiles/next.avd/userdata-qemu.img.qcow2` had no reported holder and was not copied, wiped, or recreated.
- Started one managed stock-control instance at 2026-11-04 02:46:15 +08:00, host PID 443010, from SDK `/home/rakan/dev/android-sdk/emulator/emulator`, build 37.2.13.0 (16740729), AVD `dsh-su-next-api36`, console/ADB ports 5584/5585, 4 requested cores, 2048 MB requested, SwiftShader, Vulkan disabled, and existing custom ramdisk. Emulator startup reported RAM increased to 2560 MB. Host listeners belonged to PID 443010.
- `adb-dsh -s emulator-5585 wait-for-device` timed out after 55 seconds. A single follow-up `get-state` returned `error: device 'emulator-5585' not found`; the QEMU unit remained active. No guest settings screen was opened and no guest settings were changed.
- Prior 64 launcher attempt was `adb-dsh -s 127.0.0.1:5585 shell monkey -p io.github.rakanrkk.dsh_su -c android.intent.category.LAUNCHER 1`, which returned `Events injected: 1`. The subsequent screenshot was one `adb-dsh -s 127.0.0.1:5585 exec-out screencap -p` redirected to `next64-20261104-main.png` after a 2-second delay, with a 12-second timeout. It returned `error: closed` and wrote a zero-byte file. The corresponding 63 attempt used the same `monkey` launcher with a 10-second `cmd package path` and `monkey` timeout, slept 3 seconds, then one 10-second `exec-out screencap -p` redirected to `next63-20261104-resumed-main.png`; it also produced a zero-byte file. Neither screenshot attempt ran `uiautomator`.
- Host journal for the earlier Next recovery unit records start 2026-11-04 01:09:14 and QEMU `SIGSEGV` at 01:15:55 (6m41s start-to-exit); no guest `boot_completed` timestamp is preserved for that process. A separate Magisk AVD using 37.2.13 records a `SIGSEGV` at 02:17:11 after its 02:02:38 start (14m32.834s start-to-exit); this is a different AVD and not a Next control result. Exact boot-complete-to-crash maxima cannot be calculated from the retained logs.
- Current stock control is blocked before guest UI by the missing `emulator-5585` serial mapping. The emulator process was left running for owner-directed recovery; no second emulator, ADB server, or other device was started or modified.

### Stock Settings control outcome update (2026-11-04)

- The canonical ADB Unix socket `/tmp/dsh-su-adb.sock` was already served by PID 159916 at `/home/rakan/dev/android-sdk/platform-tools/adb`. The Next QEMU unit PID 443010 owned both host listeners 127.0.0.1:5584 and :5585. Read-only `adb-dsh devices -l` identified `127.0.0.1:5585` as `device`, product `sdk_phone64_x86_64`, model `Android_SDK_built_for_x86_64`; no `adb connect` was needed. `emulator-5585` was not a registered serial.
- With `-s 127.0.0.1:5585`, `get-state=device`, `sys.boot_completed=1`, `ro.boot.qemu.avd_name=dsh-su-next-api36`, and SDK 36 were observed at 02:51:43 +08:00. This observation time is the conservative start of the stability window.
- Stock UI sequence: `input keyevent HOME` returned to `com.android.launcher3/.uioverrides.QuickstepLauncher`; `am start -a android.settings.SETTINGS` brought `com.android.settings/.homepage.SettingsHomepageActivity` to top-resumed; one short `input swipe 360 1060 360 420 420` retained Settings as top-resumed; `input keyevent BACK` returned to Launcher. No setting values were changed, no screenshot loop ran, and DSH was not launched.
- Parent-provided Next core analysis recorded the first boot-complete-to-SIGSEGV interval as 01:47:39 to 02:00:24 (12m45s); a second Main-only SIGSEGV was recorded at 02:15:47 without a boot-complete time. The current stock control remained active through 03:06:19, or 14m36s after the conservative observed boot-complete time. Unit `next-stock-control-3713-20261104.service` was active with PID 443010 at checks through 03:06:19. No host crash occurred in this observation window.
- The current emulator remains running for the parent to choose any next experiment. No renderer cause is inferred from this stock UI control.


## VC11031064 pre-diagnostic baseline (2026-11-04)

- The same stock-control unit remains active: `next-stock-control-3713-20261104.service`, PID 443010, `NRestarts=0`; it owns ports 5584/5585. The canonical Unix ADB socket `/tmp/dsh-su-adb.sock` remains on PID 159916. The target is `127.0.0.1:5585`, boot complete, AVD `dsh-su-next-api36`, SDK 36.
- App `io.github.rakanrkk.dsh_su`: package path resolves; versionCode 11031064; private data owner UID/GID 10152. Manager `com.rifsxd.ksunext`: version `v3.4.2`, versionCode 33355, private data owner UID/GID 10150. KSU profile: `stored=true`, `allow_su=true`, `use_default=true`, root UID/GID 0, empty custom groups/capabilities, inherited namespace.
- Root runtime install remains at `/data/user/0/io.github.rakanrkk.dsh_su/files/runtime/rootfs` (mode 0700, app owner UID 10152); `rootfs.version` is `r12-dsh0.2.1-rc.4-node24.22.1-ubuntu24.04.5-1dbb68f62db9`. No DSH engine was started. No `dsh-*` cgroup or guest port 3080 listener was present.
- The read-only fixture JAR SHA-256 is `8e49765cf8e56c289133eef3b9f0852f50e87942f2ddd5f60fb42100200ef486`, pushed to `/data/local/tmp/grants-readback64.jar` with mode 0444, then run as root with `CLASSPATH=/data/local/tmp/grants-readback64.jar app_process /system/bin io.github.rakanrkk.grantsreadback64.Main`. Output: UID 10152; `canRequestPackageInstalls=false`; `ignoresBatteryOptimizations=false`; `WRITE_SECURE_SETTINGS=true`; `POST_NOTIFICATIONS=true`; `RECORD_AUDIO=true`. No settings or grants were written.
- `enabled_accessibility_services` contains this app's `PhoneA11yService`; `accessibility_enabled=1`; `global always_finish_activities=null`. `REQUEST_INSTALL_PACKAGES` reports `No operations / Default mode: default`; `dumpsys deviceidle whitelist` has no entry for the app. Display reports 720x1280, active/supported 60.000004 Hz; system `peak_refresh_rate` and `min_refresh_rate` both return `null`.
- This is the baseline for the planned manifest-only `EnableImpeller=false` diagnostic release. No diagnostic APK has been installed and no app/UI or engine start was performed for that candidate.


## Manifest-only Impeller opt-out control on VC11031064 (2026-11-04)

### Artifact and install

- Diagnostic APK `/home/rakan/projects/dsh-Su-worktrees/root-renderer-diag64/app/build/lab-artifacts/diag64-no-impeller/dsh-su-x86_64-release-vc11031064-1.0.9-internal.6-044c1cbe787c76810b858817eb05c20371a00cb881962a53808f992e85840e9c.apk`, 205418652 bytes, SHA-256 `044c1cbe787c76810b858817eb05c20371a00cb881962a53808f992e85840e9c`; metadata sidecar SHA-256 `91114af291ab460b881b6e13913205bc1ae0a62e8ea07a34a713e890ce9cfde1`. APK signer cert SHA-256 `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`. `aapt dump xmltree` showed application manifest metadata `io.flutter.embedding.android.EnableImpeller` with value false.
- Installed with `adb install -r --no-streaming`; result `Success`. Version remained VC11031064 / 1.0.9-internal.6, app UID 10152, Manager UID 10150, KSU `allow_su=true/use_default=true`, and rootfs version r12. No app data was cleared and no permissions/app-ops/settings were manually written.
- The same Next emulator process remained PID 443010, `NRestarts=0`, Emulator 37.2.13 build 16740729, SwiftShader with Vulkan disabled, API 36. No intent renderer extras or runtime software-rendering flag were supplied.

### Main, opt-out log, and RootReady

- The app was force-stopped and launched normally from its launcher. Main start marker: 2026-11-04 04:44:51.852 +08:00. New Main PID 27728, top-resumed `LauncherMist`, UID 10152. PID-filtered logcat contained `I/flutter (27728): [IMPORTANT:flutter/shell/common/shell.cc(528)] [Action Required]: Impeller opt-out deprecated.`
- One normal UI Start produced cgroup `dsh-87697144-8c7`, with PIDs 28132 and 28173, both UID 0 and executable `/opt/node/bin/node`; `/proc/net/tcp` showed 127.0.0.1:3080 LISTEN. The cgroup and listener were first confirmed immediately after the 04:45:57 post-Start screenshot. The Local engine screen captured at 04:48:15.074 showed `Running · 127.0.0.1:3080`, DSH `v0.2.1-rc.4`, and Node.js `v24.22.1` (3m23s after Main start).

### Grant API readback and normal Stop

- Before Main launch, the read-only `grants-readback64` fixture returned UID 10152; `canRequestPackageInstalls=false`; `ignoresBatteryOptimizations=false`; `WRITE_SECURE_SETTINGS=true`; `POST_NOTIFICATIONS=true`; `RECORD_AUDIO=true`.
- After engine Start and normal UI Stop, the same fixture returned `canRequestPackageInstalls=true`; `ignoresBatteryOptimizations=true`; and the remaining three values still true. `REQUEST_INSTALL_PACKAGES` app-op read back `allow`, and `dumpsys deviceidle whitelist` listed `io.github.rakanrkk.dsh_su`, UID 10152. No manual grant, app-op, or settings write was made during the run.
- Normal UI Stop was confirmed on screen at 04:49:08.480. Cgroup `dsh-87697144-8c7` was absent; PIDs 28132 and 28173 were absent; no 127.0.0.1:3080 LISTEN entry remained (only a non-listening TIME_WAIT socket row remained). Main PID 27728 remained alive and top-resumed after returning to Main. Screenshot evidence: `diag64-main-20261104-0444.png`, `diag64-started-20261104-0444.png`, `diag64-engine-running-20261104-0444.png`, and `diag64-engine-stop-confirmed-20261104-0444.png` under `/home/rakan/dev/avd/tasks/next-app/`.

### Host stability window

- Window start is the Main marker 04:44:51.852 +08:00, not the preceding stock-idle interval. The unit and canonical ADB target were checked at 04:52:52, 04:53:59, 04:55:05, 04:56:08, 04:57:14, 04:58:21, and 04:59:27; all returned QEMU PID 443010, `NRestarts=0`, and ADB `device`. Final host check at 05:00:15.821 still showed the unit active, PID 443010, `NRestarts=0`. Total Main-start observation was 15m23.97s, exceeding 14m36s. No host crash occurred. The emulator remains running for the next owner decision.
- This run confirms the manifest opt-out path was exercised and the APK reached RootReady on this configuration. It does not establish that Impeller caused the earlier host crashes.


## VC11040652 fresh KernelSU Next acceptance - initial denial stage (2026-11-04)

- Frozen production APK `/home/rakan/projects/dsh-Su-worktrees/root-candidate65/app/build/lab-artifacts/dsh-su-x86_64-release-vc11040652-1.0.9-internal.7-f256e562f2aa5dc6d956b1f5dd5a70f1c506a38e9155f2f42dab876c9054901b.apk`, 205432308 bytes, SHA-256 `f256e562f2aa5dc6d956b1f5dd5a70f1c506a38e9155f2f42dab876c9054901b`; metadata sidecar SHA-256 `534fb706a487004cc882d32a74af09f0f4e9dc1802a3805f2b6de1911576fac8`; signer cert SHA-256 `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`. Manifest declares `io.flutter.embedding.android.EnableImpeller=false`.
- Before uninstall, VC11031064 was UID 10152 and its KernelSU profile was `stored=true/allow_su=true/use_default=true`. Normal engine Stop had already removed its root cgroup and 3080 listener. In KernelSU Next Manager v3.4.2, only the old `io.github.rakanrkk.dsh_su` Superuser switch was turned off; readback became `allow_su=false`. `adb uninstall io.github.rakanrkk.dsh_su` returned `Success`; app-private data disappeared and Manager UID 10150 remained.
- Fresh 65 install via `install -r --no-streaming` returned `Success`; versionCode 11040652 / `1.0.9-internal.7`, new UID 10153. Initial `ksud profile get` was `stored=false/allow_su=false/use_default=true`. Before first launch, the read-only fixture returned all five false: `canRequestPackageInstalls`, `ignoresBatteryOptimizations`, `WRITE_SECURE_SETTINGS`, `POST_NOTIFICATIONS`, and `RECORD_AUDIO`. Accessibility system switch was 0 with no enabled service.
- First Main PID 2707 launched at 07:34:04.942 +08:00; PID-filtered logcat contained `[Action Required]: Impeller opt-out deprecated.` The onboarding default selected This phone; continuing triggered the local runtime install failure status `Installation incomplete / Couldn't extract files`, which exposed a Retry button. No OS permission prompt appeared. `/data/user/0/io.github.rakanrkk.dsh_su/files/runtime/rootfs` was absent, no `dsh-*` cgroup or 3080 LISTEN existed, and ActivityManager had no DSH RootService. Notification dump showed app importance `NONE`, no matching NotificationRecord, and no Android notification dialog was shown.
- The exact DSH package row in Manager (new UID 10153 verified from app data owner) was switched to `ROOT`; Shell and WebView Zygote remained `UMOUNT`. The list screen showed DSH SU `ROOT`, but `ksud profile get` still returned `stored=false/allow_su=false`. One ordinary Retry tap was performed at 07:54:48; the UI remained at `Installation incomplete / Couldn't extract files`, the five API values remained false, and rootfs/cgroup/3080 remained absent. No further retry or shell-based grant was performed. This is the current blocking evidence for the new-UID Manager/profile mismatch.
- Screenshots are under `/home/rakan/dev/avd/tasks/kernelsu-next-candidate65/`: `first-main-settled.png`, `onboarding-step3-settled.png`, `preflight-retry-details.png`, `superuser-after-grant.png`, and `retry-after-root-allow.png`. Next QEMU remains PID 443010, `NRestarts=0`, Emulator 37.2.13/API 36; no other VM or ADB service was changed.

## VC11040652 KernelSU Next acceptance recovery (2026-11-04)

- On takeover, the specified `127.0.0.1:5585` target was `device`, boot-complete, API 36, and package `io.github.rakanrkk.dsh_su` versionCode 11040652 ran as UID 10153. The canonical ADB socket remained `/tmp/dsh-su-adb.sock` on PID 159916; QEMU PID 443010 owned 5584/5585 with `NRestarts=0`. Only the 5585 VM was operated.
- Before this run's UI Start, official `ksud profile get --uid 10153 io.github.rakanrkk.dsh_su` already returned `stored=true`, `allow_su=true`, default root UID/GID 0, inherited namespace. UID 10152 remained stored with `allow_su=false`. This run did not edit KernelSU profiles or Manager settings; it verified the current UID's effective profile through successful product RootService startup.
- Existing onboarding was complete. One ordinary product UI Start showed `Running · 127.0.0.1:3080`, DSH `v0.2.1-rc.4`, and Node.js `v24.22.1`; ActivityManager reported the DSH package's `DshService` foreground with notification ID 3080. Cgroup `/sys/fs/cgroup/dsh-19431d17-e98` contained Node PID 32344, whose executable was `/opt/node/bin/node` and real UID/GID was 0.
- The existing read-only `grants-readback64.jar` reported package UID 10153 and all five values true: `canRequestPackageInstalls`, `ignoresBatteryOptimizations`, `WRITE_SECURE_SETTINGS`, `POST_NOTIFICATIONS`, and `RECORD_AUDIO`. Android shell independently returned SDK 36 and `cmd package path io.github.rakanrkk.dsh_su` resolved the installed APK.
- Product Root Terminal showed shell `id` as UID 0, Node REPL v24.22.1, `process.getuid()` as 0, and a SHA-256 result for the fixed input `dsh`. Node `fetch("https://example.com")` resolved to HTTP 200 without using a model API key. The PRoot terminal does not include Android `getprop` or `cmd`; those Android reads were taken separately through the target shell.
- One normal UI Stop returned the engine screen to `Stopped`. The DSH foreground service, `dsh-*` cgroup, Node process, and guest 127.0.0.1:3080 LISTEN were absent at checks through 2026-11-04 09:54:35 +08:00, over 30 seconds after Stop. The stock-control unit stayed active with PID 443010 and `NRestarts=0`; canonical ADB still returned `device`.
- Evidence screenshots from this run are `current-started.png`, `current-node-rootuid.png`, `current-node-crypto.png`, `current-terminal-network.png`, and `current-engine-stop-result.png` under `/home/rakan/dev/avd/tasks/kernelsu-next-candidate65/`. The no-key chat already present in the app was left unchanged. Shell and WebView profiles, global ADB state, other devices, forwarding, APKs, source, and Git state were not changed.

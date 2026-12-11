# Candidate 65 Magisk preflight

Date: 2026-11-04

## Frozen artifact verified

- APK: `/home/rakan/projects/dsh-Su-worktrees/root-candidate65/app/build/lab-artifacts/dsh-su-x86_64-release-vc11040652-1.0.9-internal.7-f256e562f2aa5dc6d956b1f5dd5a70f1c506a38e9155f2f42dab876c9054901b.apk`
- Size: 205432308 bytes; SHA256: `f256e562f2aa5dc6d956b1f5dd5a70f1c506a38e9155f2f42dab876c9054901b`.
- Metadata JSON SHA256: `534fb706a487004cc882d32a74af09f0f4e9dc1802a3805f2b6de1911576fac8`.
- `apksigner verify` passed; signer cert SHA256 `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`.
- `aapt dump badging`: package `io.github.rakanrkk.dsh_su`, versionCode `11040652`, versionName `1.0.9-internal.7`.
- Source HEAD provided: `88c1e50039cac2160d8c67ae6f2d58f1289816bb`.

## Initial device preflight (before install)

- The expected closeout unit PID 421003 was no longer running when this stage began. Its journal records Emulator 37.2.12.0 started at `2026-11-04 02:22:47.548 CST` and exited at `2026-11-04 02:42:31.108 CST`, `SIGABRT` (status 6), peak RSS 2.5 GiB. No emulator listener remained on 5581; canonical wrapper query `adb-dsh -s 127.0.0.1:5581 get-state` returned `device not found`.
- Shared Unix ADB remained PID 159916 at `/tmp/dsh-su-adb.sock`; no server restart or other device operation occurred.
- No coredumpctl record or matching `/var/lib/systemd/coredump` file exists for PID 421003. Filesystem free space was 323 GiB at check time.
- At this preflight point, candidate 65 was not installed and this stage did not change AVD data, DSH package, Manager policy, source tree, or Git state. RootReady, permission, Impeller, and app behavior had not yet been collected.
- Last available guest closeout evidence from the prior stage was boot complete with engine stopped and the temporary readback fixture removed. No DSH activity followed that closeout before this preflight.

## RootReady live continuation

- Serial `127.0.0.1:5581` remained `device`, SDK 36, package versionCode `11040652` / versionName `1.0.9-internal.7`.
- App PID 2898 UID 10156; DSH root process PID 3095 UID 0; `runc` PID 3125 UID 0; `node` PID 3144 UID 0. Node cgroup is `/sys/fs/cgroup/dsh-7acaf4e3-e8a`; the other three processes reported root cgroup.
- Guest `/proc/net/tcp` showed `127.0.0.1:3080` in LISTEN state. Port field is hex `0C08`; any earlier assertion based on `0C10` is invalid. Preserve earlier raw evidence unchanged.
- The read-only grants fixture SHA-256 was `8e49765cf8e56c289133eef3b9f0852f50e87942f2ddd5f60fb42100200ef486`; it was pushed to `/data/local/tmp/grants-readback64.jar` and chmod 0444.
- Running the fixture through ordinary ADB shell `app_process` returned `uid=10156`, `POST_NOTIFICATIONS=true`, `RECORD_AUDIO=true`, `WRITE_SECURE_SETTINGS=true`, and `ignoresBatteryOptimizations=true`; `canRequestPackageInstalls` raised `java.lang.SecurityException` in that shell execution context. PackageManager output independently showed POST_NOTIFICATIONS and RECORD_AUDIO granted, and `REQUEST_INSTALL_PACKAGES` app-op `allow`. These are not a successful app-root-context API readback; a supported in-app/root Node runner is still required for the first API call and remaining bounded app-root smoke.

## Product Root Terminal and read-only platform probe

- Main's chat composer created the only local terminal session with the fixed text `Local terminal verification session.`; the UI displayed `No DeepSeek API key yet`, and no model key was configured. All features showed the Workspace terminal card; its `bash` terminal displayed the real `root@localhost` prompt and `id -u` returned `0`.
- Magisk Manager baseline: DSH SU allowed, Shell (`com.android.shell`) denied. Under the explicit one-device temporary-read authorization, Shell was allowed only for the read-only platform fixture and returned to denied afterward; DSH SU remained allowed. The final Manager screenshot shows DSH SU checked and Shell unchecked.
- Fixture SHA-256 `8e49765cf8e56c289133eef3b9f0852f50e87942f2ddd5f60fb42100200ef486`. Product Root Terminal execution produced no stdout and left one `app_process` alive; that exact test process was terminated from a second Product Root Terminal tab. The same fixture, run as temporary Magisk Shell-root instrumentation with a 15-second watchdog, reported package UID 10156 and all five APIs true: `canRequestPackageInstalls`, `isIgnoringBatteryOptimizations`, `WRITE_SECURE_SETTINGS`, `POST_NOTIFICATIONS`, `RECORD_AUDIO`. The adb process returned exit 1 after the fixture output; no `APP_PROCESS_EXIT` trailer was captured, so the fixture process exit is not a pass. These API values are instrumentation evidence, not product Root proof.
- One attempted read-only log lookup had incorrect `adb shell` quoting: `sh -c` received `find` as its command and enumerated paths from `/`. The result contained path listings only; no file contents, credentials, or app logs were read. The mistaken command was not repeated. Shell authorization was subsequently restored to denied.

- Candidate65 Root Terminal bounded smoke passed on the existing session: native `getprop ro.build.version.sdk=36`, `cmd package path`, `pm path`, Binder `service list` (19398 bytes), PTY `getprop` exit 0/value 36; Node crypto returned 32 bytes and `/dev/random` plus `/dev/urandom` each returned 32 bytes; DNS returned two records and HTTPS HEAD returned 200 with TLS authorized. Probe stdout and status files were read from this device's `/data/local/tmp` after execution by the Root Terminal process.
- Phone MCP probe was attempted after Phone control still showed Off; the product Root Terminal filesystem did not contain `/opt/dsh-app/phone/relay.cjs` or `/var/lib/dsh-app/phone/bridge.json`, so the existing relay child returned `MODULE_NOT_FOUND`; only tool script summaries/status were collected, no bridge configuration was read. Phone control was then enabled through DSH Settings; Android's DSH Phone Control accessibility component was already enabled (`accessibility_enabled=1`). The DSH UI now says `Ready to control your phone` but still reports `Service disconnected. Turn it off and on again.`; the documented UI Stop was performed before any restart to pick up this setting change.
- Stop evidence: tapping the DSH Go notification's `STOP` action left App PID 2898 alive, removed RootService/runc/Node from `ps`, removed cgroup `/sys/fs/cgroup/dsh-0f15693f-934`, and removed the guest listener at 127.0.0.1:3080.

## Post-onboarding Root Terminal and final stop

- The first phone MCP probe failed while Phone control was Off: the Root Terminal did not have the relay or private bridge file. After enabling Phone control in DSH settings and confirming the Android DSH Phone Control accessibility component was enabled, the app was stopped and started through the normal UI. The post-start Product Root Terminal path probe found both `/opt/dsh-app/phone/relay.cjs` and `/var/lib/dsh-app/phone/bridge.json` present; configuration contents were not read.
- Post-restart RootReady: App PID 5729 UID 10156; RootService PID 5893 UID 0; runc PID 5922 UID 0; Node PIDs 5944 and 5970 UID 0; cgroup `/sys/fs/cgroup/dsh-c2f3851f-719`; guest `/proc/net/tcp` showed `127.0.0.1:3080` LISTEN. The same Product Root Terminal MCP probe listed 13 tools. `apps` returned `isError=false`, text 513 bytes; `screen` returned `isError=false`, text 515 bytes; both returned 0 image bytes. The probe printed no screen contents, tokens, or bridge configuration.
- Product Root Terminal checks from the preceding run remain applicable to the unchanged rootfs inputs: Node crypto 32 bytes; `/dev/random` and `/dev/urandom` 32 bytes each; Android native getprop SDK 36, `cmd package path`, `pm path`, Binder service list 19398 bytes, and PTY getprop 36 all succeeded; DNS returned two records and HTTPS HEAD returned 200 with TLS authorized. Their raw summaries and exit files are in `/home/rakan/dev/avd/tasks/magisk-candidate65/` (`native-pty-probe.*`, `node-crypto-probe.*`, `dns-https-probe.*`, `phone-mcp-probe.*`, `path-probe.*`).
- A normal notification `STOP` ended the final run. After a 30-second stability window the emulator remained `device`, `sys.boot_completed=1`; only App PID 5729 UID 10156 remained among DSH/runc/Node processes; no 3080 LISTEN entry remained; cgroup `/sys/fs/cgroup/dsh-c2f3851f-719` was absent. The emulator remains warm with the engine stopped.
- The 30-second final device-state readback is in `/home/rakan/dev/avd/tasks/magisk-candidate65/final-stop-state.txt`.

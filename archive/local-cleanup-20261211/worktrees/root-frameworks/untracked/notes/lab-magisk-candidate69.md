# Magisk candidate 69 internal.0 coverage regression

- Device: Magisk API 36 emulator `127.0.0.1:5581`, Emulator 37.2.12. Existing app was candidate 67, versionCode 11041954, UID 10157. Before upgrade, Magisk Manager showed DSH allowed and Shell denied.
- Candidate 69 APK SHA-256: `9d3c53df390a8aad08f6867fc6197a1a00225498019aee7f6d069ebcd76f1c66`; size 205441816 bytes; source `e1c4d582`; versionCode 11041954, version 1.1.0.
- `adb install -r` returned `Success`; package UID remained 10157 and versionCode read back as 11041954. Magisk Manager continued to show DSH allowed and Shell denied.
- Ordinary Main Start and one ordinary UI retry did not reach RootReady. Main showed `Engine isn't running` / `Not connected`; process readback showed App PID 10540 UID 10157 and DSH root service PID 10755 UID 0, with no runc, Node, 3080 LISTEN, or DSH cgroup.
- Phone Control began On and DSH accessibility was enabled. It was toggled Off then On through the normal settings UI; the UI reported the setting takes effect when the engine starts. The resulting Start attempt remained in error. Phone Control is left On.
- The engine details page reports `Engine error. See logs for details.` Its log panel says previous root container cleanup is unconfirmed and `runc stop not confirmed: notRunning`, followed by `previous root cleanup remains unconfirmed; retry stop or reset`. Stop and Restart controls are disabled. No DSH Go notification was present. No Reset or force-stop was used.
- After a 30-second observation window the emulator remained `device`, `boot_completed=1`, package UID 10157/versionCode 11041954; App PID 10540 and root service PID 10755 remained, with no runc/Node, 3080 LISTEN, or DSH cgroup. The VM remains warm. Shell authorization remains off.
- Live checkpoint: `/home/rakan/dev/avd/tasks/release-matrix64/phase69-live-5581.json`.

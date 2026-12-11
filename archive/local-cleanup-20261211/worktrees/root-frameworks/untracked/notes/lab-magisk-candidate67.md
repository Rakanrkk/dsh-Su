# Magisk candidate 67 internal.9 coverage regression

- Device: Magisk API 36 emulator `127.0.0.1:5581`, Emulator 37.2.12. Initial install was candidate 66 internal.8, versionCode 11040922, UID 10157; Manager showed DSH allowed and Shell denied.
- Candidate 67 APK: `/home/rakan/projects/dsh-Su-worktrees/root-candidate67/app/build/lab-artifacts/dsh-su-x86_64-release-vc11041140-1.0.9-internal.9-0586a14ab9eed29630264da67659b8f8bd568d579b989827148105102f251b4a.apk`, SHA-256 `0586a14ab9eed29630264da67659b8f8bd568d579b989827148105102f251b4a`; source `0eb20499d3c9e392e1c561ad55ab1d315729ea94`.
- `adb install -r` returned `Success`. Package versionCode became 11041140; UID stayed 10157. Manager still showed DSH allowed and Shell denied.
- Ordinary UI Start reached RootReady. Product Root Terminal `id -u` returned `0`. Android host process readback: RootService PID 10048 UID 0, runc PID 10075 UID 0, Node PIDs 10095 and 10127 UID 0; cgroup `dsh-391256fd-ade`; guest `/proc/net/tcp` showed `127.0.0.1:3080` LISTEN.
- Notification `STOP` ended the runtime. After 30 seconds, ADB remained `device`, `boot_completed=1`; only DSH App PID 9861 UID 10157 remained; no RootService/runc/Node, 3080 LISTEN, or DSH cgroup remained. Emulator stays warm, engine stopped. Shell grant remained off.
- Live checkpoint: `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-5581.json`.

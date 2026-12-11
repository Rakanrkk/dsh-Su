# KernelSU 清洁验收（emulator-5582 / dsh-su-kernelsu-api36）

## 状态（2026-11-03 13:25 +08:00）

- 基座通过：固定输入 `profiles/kernelsu/initrd-std32680.img` sha256 `040848482bd67497901c7dd073812eeb826d66bc3a3aa4f74dcae17478eb59e6`；`AVD/ramdisk.img` symlink 指向该文件。冷启动后 `su -V=32680`、`su -v=3.3.1:KernelSU`、`su 0 id -Z=u:r:ksu:s0`；ksud 为 UAPI5/LKM。Manager UI Working / 32680-5 / LKM。
- 共享 ADB 5037 PID51730 未重启。磁盘未重建：`userdata-qemu.img` qcow2、`cache.img` raw 预检通过，mtime 仍为 2026-11-03 04:44:13；冷启动保留现有包数据。
- 渲染链：SDK 37.2.13 和 37.2.12 侧装二进制均用 `-gpu lavapipe`。日志确认 `vulkan_mode_selected:lavapipe`、`gles_mode_selected:swangle`；实际 GLES 为 ANGLE/Mesa llvmpipe（Vulkan 1.4.318），ES 3.1.0。
- e7b APK sha256 `e7b77e663e57f4b6f97902662049d3154fb26449f62dad54cd03b48811ba3fc5`（VC11031041）已完整重装，设备端哈希一致、UID10151；包数据未被清空。

## DSH Main 未通过

- 37.2.13 和 37.2.12 共三次启动 e7b 后 qemu 无栈消失，间隔 10–50 秒。console 最后活动均为 UID10151 RenderThread 调用 graphics allocator/mapper，随后宿主进程退出。
- KernelSU Manager 冷启动 UI 稳定（pid2082，12 秒后截图），同实例随后 DSH 触发退出；KSU 基座不受影响。
- 第一次 37.2.13 实例冷启动后 ADB 未注册且 5582/5583 无监听，无栈退出；由 owner 终止并留日志。

## 现场

- 不再重复安装/启动 e7b；等新正式签名/AOT 候选 37448ce VC11031050。
- 崩溃 handoff：`magisk-crash-handoff-20261103T052104Z.log`、`magisk-crash-handoff3-20261103T052321Z.log`；完整 emulator 日志同目录。
- 证据目录：`/home/rakan/dev/avd/profiles/kernelsu/evidence/clean-acceptance/`。
- 未决：Magisk owner 原生 signal/stack；新包可用后按全新输入再测。

## Update 20261103T063401Z

- VC11031051 (APK sha256 c4145c448906f9e86fcc467e2b7909016e74e0074230d8ffce140bef5feb8ad3, source f9603e075e0c58ebdf7c627d641a910c2e659b79, debug cert, EnableImpeller=false) installed with UID10151 intact.
- KSU userspace repair via Manager Settings > Uninstall > Restore stock image: /system/bin/su and /data/adb/ksud restored, su -V=32680, ksud UAPI5/LKM; no Next, no ramdisk/kernel change, no image rebuild.
- First attempt after repair hit libsu no-root-shell; granting Superuser for UID10151 in Manager resolved it. This step was required before App RootReady.
- Runtime results at 14:21-14:33 +08:00: runc CID dsh-c19224ae-ae8 running pid4759 with /sys/fs/cgroup/dsh-c19224ae-ae8; UI Start/Stop verified (Stop -> runc 137, listener and cgroup gone, UI Stopped; Start -> new CID dsh-445eea07-cba pid5104, listener inode57327, cgroup recreated, DSH listening 3.241s).
- AppDeath cleanup verified at 14:33:11 +08:00 via am force-stop: app/root-service/runc/Node gone, 3080 listener gone, cgroup dsh-445eea07-cba removed, runc list retains only historical stopped CID.
- Renderer A/B: manifest EnableImpeller=false honored; full Dart UI stable with host backend lavapipe/ANGLE Mesa llvmpipe. Engine lacks a Skia log string on Flutter 3.47.7 x64; absence of Skia text is not proof of backend, Impeller shutdown is proven by opt-out log plus stable UI.
- Current state: app stopped, no owned cgroups, emulator stays running for next instruction.

## Terminal probe update 20261103T082428Z

- Original UI terminal path opened for session created through New chat: bash at /root/workspace, root prompt, id -u = 0. Node/Python UID checks were not completed because host-side adb input text mangles quotes and spaces; repeated node DNS commands produced shell syntax errors, not engine failures.
- Correct acceptance for terminal RPC id/node/python/file/DNS requires the original helper path (tooling/lab/terminal-root-smoke.mjs -> dsh_terminal_probe.dart) and the current launch token from RuntimeState via the debug VM service; the redacted dsh.log line cannot be used.
- Engine control path for Suki: main screen right side status pill near New chat -> drawer bottom This phone Running -> Switch host sheet -> select This phone -> Local engine page (Running 127.0.0.1:3080, Start/Stop/Restart capsules, Startup switches, Logs card). Stop confirms with a dialog; Start is the primary capsule on the same page. Screenshots saved as dsh-engine-screen.png, dsh-stop-confirm.png, dsh-after-restart.png in clean-acceptance evidence.
- Current state: app process 5255, active runc CID dsh-0421b4de-bb3 pid5367, cgroup /sys/fs/cgroup/dsh-0421b4de-bb3, 3080 listener present, emulator running.

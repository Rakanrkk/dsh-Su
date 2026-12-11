# Magisk candidate 62（emulator-5580）

记录日期：2026-11-03

## AVD 与安装

- Emulator 37.2.12.0（build 16428233），Android API 36，x86_64；GPU 为 lavapipe，CPU 2 核。启动参数请求 2048 MB，Emulator 将 RAM 提升到 2560 MB；guest `/proc/meminfo` 的 `MemTotal` 为 2532296 kB。
- 5580 由独立 profile 名 `dsh-su-magisk-candidate62` 启动，ADB 经共享 wrapper 手动连接 `127.0.0.1:5581`。profile 元数据位于 `/home/rakan/dev/avd/profiles/dsh-su-magisk-candidate62.avd`；Magisk userdata 与 encryption key 沿用 `/home/rakan/dev/avd/dsh-su-root-api36.avd`。未 wipe、uninstall 或 clear app data。
- 首次 alias 启动的 `hardware-qemu.ini` 指向新 profile 的 userdata，guest 中没有 candidate 61 App。后续启动显式传入原始 `-data .../userdata-qemu.img` 与 `-encryption-key .../encryptionkey.img`，确认实际硬件配置指向 Magisk AVD 原镜像，App UID 与授权随数据保留。
- APK：`dsh-su-x64-debug-vc11031062-1.0.9-internal.4-c77f1a6a25c39705e9d6424d76ac14ccbfaa41114320b13225ccab3659ba1e72.apk`；SHA256 `c77f1a6a25c39705e9d6424d76ac14ccbfaa41114320b13225ccab3659ba1e72`；source `ded0e900996823989fe0fabf80c64df99e2efd70`。`adb install --no-streaming -r` 返回 `Success`，`versionCode=11031062`、App UID `10154`、Magisk policy `10154=2`；`su 0 id` 返回 UID 0。
- Emulator 自身尝试连接默认 ADB 5037 并记录连接失败；本轮设备操作均由 `/home/rakan/dev/avd/tasks/adb-service-recovery/adb-dsh` 指定 `127.0.0.1:5581` 完成。

## RootReady

首次正常启动的 App PID `2066`、UID `10154`；runc PID `2312`、UID 0；Node PID `2334`、UID 0，executable `/opt/node/bin/node`，cgroup `/dsh-86847f4a-775`；`127.0.0.1:3080` 处于 LISTEN。

App 日志记录：默认 root shell 探测后，`/system/bin/su` 以 `NoShellException` 失败，随后选择 `/debug_ramdisk/su`（status 1）。手机操控开关启用并重启引擎后，Node cgroup 为 `/dsh-9327d871-1f4`；再次正常启动时为 `/dsh-cbb317c5-813`，两次均观测到 3080 listener。

## Phone MCP

candidate 62 初次 Main 启动时 Phone control 为 Off，guest relay 与私有 bridge 配置尚未生成。通过 App 界面开启 Phone control 并启用 Android 无障碍服务后，引擎启动生成 `/opt/dsh-app/phone/relay.cjs`、`phone.patch.yml` 与 `/var/lib/dsh-app/phone/bridge.json`；配置文件权限为 0600，未读取或记录其内容。

Node `v24.22.1` 通过 rootfs 内 `@modelcontextprotocol/client` 2.2.0 与 StdioClientTransport 启动原 relay。`listTools` 返回 13 项：`apps`、`open`、`intent`、`notify`、`clipboard`、`screen`、`collect`、`tap`、`type`、`scroll`、`key`、`tap_xy`、`handoff`。只调用 `apps` 与无参数 `screen`：两者 `isError=false`，文本分别为 513 和 509 bytes，图像均为 0 bytes；屏幕内容没有写入记录。

## Android native 与 PTY

rootfs 中 `/system/bin/cmd`、`pm`、`getprop`、`service` 可执行；`/system/apex` 有内容；`/dev/binder` 指向 `/dev/binderfs/binder`，binderfs 提供 binder、hwbinder、vndbinder；`/dev/ptmx` 与 `/dev/pts/ptmx` 存在。

通过 guest 进程执行的只读命令均 exit 0：`getprop ro.build.version.sdk` 返回 `36`；`cmd package path` 与 `pm path` 均找到已安装 App；Binder `service list` 返回 19398 bytes。rootfs 的 node-pty PTY 中执行 `getprop ro.build.version.sdk` 也 exit 0，输出 112 bytes，其中包含 linker configuration warning 与 `36`。

## DNS 与 HTTPS

rootfs Node 对 `example.com` 的 DNS lookup 得到 2 条记录；HTTPS HEAD 返回 HTTP 200，TLS `authorized=true`。

## Stop 清理

两次均从 DSH Go FGS 通知的 Stop 按钮停止引擎。最终检查：3080 不再监听，runc 与 Node PID 均不存在，cgroup `/dsh-cbb317c5-813` 已移除，runc container list 为空，DSH Go running 通知匹配数为 0，guest `bridge.json` 不存在；App 主进程 `2066` 保持运行。Phone control master 仍开启，engine 为 Stopped；停止后 App 页面显示无障碍服务 disconnected，系统 Accessibility 页在 MCP 验收时显示 DSH Phone Control 为 On。

完成后关闭本轮 Emulator 进程，5580/5581 端口均已释放。alias profile 的注册文件、`config.ini` 与运行配置保留；本轮启动生成的 alias cache、encryption-key 与 userdata 镜像文件已清除。Magisk 原 userdata 与 encryption-key 镜像保留。

验收脚本与截图：`/home/rakan/dev/avd/tasks/magisk-candidate62/`（`root-ready-summary.sh`、`phone-mcp-probe.mjs`、`native-pty-probe.mjs`、`dns-https-probe.mjs`、`ui-nav-targets.sh`、`phone-control-page.png`）。
## Candidate 63 warm-up（2026-11-03）

- 重启同一 Magisk profile alias，显式沿用 `/home/rakan/dev/avd/dsh-su-root-api36.avd/userdata-qemu.img` 与 `encryptionkey.img`；未 wipe、clone 或改动其它 AVD。Emulator 37.2.12.0、2 核、lavapipe；guest boot complete，RAM 2560 MB。
- wrapper serial `127.0.0.1:5581` 为 device；VC11031062、App UID 10154、Magisk policy `10154=2`、`su 0 id` UID 0。App PID 1490；runc 与 Node 不存在，3080 无 listener，engine 保持 Stopped。
- 5580 保持运行，等待 candidate 63 APK 与 hash。
## Magisk candidate 63（2026-11-04）

- APK `/home/rakan/projects/dsh-Su-worktrees/root-compat/app/build/lab-artifacts/dsh-su-x64-debug-vc11031063-1.0.9-internal.5-37d52865a3120539d4fb1e39dc06415214d62baa5134ec106041a4aff9e1f5ca.apk`，SHA256 `37d52865a3120539d4fb1e39dc06415214d62baa5134ec106041a4aff9e1f5ca`，HEAD `d8e210fd32370c4c5a615e8cc23e48cadc034552`。在 `127.0.0.1:5581` 使用 wrapper `install -r`，未卸载 DSH 或清理数据；`versionCode=11031063`、`versionName=1.0.9-internal.5`、App UID 10154、Magisk policy `10154=2`，`su 0 id` 为 UID 0。
- 正常 Main 启动日志：`/system/bin/su` 以 `NoShellException` 失败，`/debug_ramdisk/su` 被选中，status 1。第一次 RootReady 的 App PID 2099、runc PID 2396 UID 0、Node PID 2425 UID 0，cgroup `/dsh-b65af26d-ca7`，`127.0.0.1:3080` LISTEN。
- guest MCP `listTools` 返回 13 项：apps、open、intent、notify、clipboard、screen、collect、tap、type、scroll、key、tap_xy、handoff。`apps` 与 `screen` 均 `isError=false`，文本分别 513、545 bytes，图像均 0 bytes；未输出屏幕内容或 bridge 配置。
- Android native 命令：`getprop ro.build.version.sdk=36`、`cmd package path` 与 `pm path` 成功、Binder `service list` 输出 19439 bytes；PTY 中 `getprop` exit 0、值 36。Node crypto 随机输出长度 32；`/dev/random` 与 `/dev/urandom` 各读 32 bytes 成功。DNS 查得 2 条记录；HTTPS HEAD `example.com` 返回 200，TLS `authorized=true`。
- Files UI 验收文件位于 guest `/root/workspace/magisk63-private-acceptance`：目录 root:root、0700；`payload.txt` root:root、0600、32 个零字节，SHA256 `66687aadf862bd776c8fc18b8e9f8e20089714856ee233b3902a591d0d5f2925`。absolute link 指向 `/root/workspace/magisk63-private-acceptance/payload.txt`，relative link 指向 `payload.txt`。Files tab 显示三项各 32 B。payload 的 Open in another app 与 File Share 均经 intermediate helper SHA `6d1f36f2e86b6228c4364d83a01c55e0fc472c3824f715f09968b7a7b282fe7e` 实际读取成功：非 root UID 10152 分别收到 `ACTION_VIEW` 与 `ACTION_SEND`，每次 32 bytes、SHA 与源相同；App cache `guest-artifact-8093446584820448742.tmp` 为 UID 10154、GID 20154、0600，32 bytes、SHA 相同。读后源目录/文件仍为 0700/0600、UID 0。absolute link 与 relative link 各从 Files UI 打开一次，均显示 `This isn't a file`；未重试、未对 symlink 分享。链接解析验收未通过。guest 测试目录与 cache 临时文件已清理。
- 用户提供的 helper SHA `fbf8b1c250e79331da225add171439f0f02526ef39143e85365c3e17c81d86bb` 包内 DEX 路径为 `dex/classes.dex`，安装返回 `INSTALL_FAILED_INVALID_APK: ... code is missing`。曾将其重打包为根目录 `classes.dex` 的临时副本 SHA `d0fdda0064ae1a82a7f6356e7b654e3ab4e8ddffbd5b6be0bab3aa6167041e28` 并成功安装。之后共享路径上的 helper 变为 SHA `6d1f36f2e86b6228c4364d83a01c55e0fc472c3824f715f09968b7a7b282fe7e`，其实际 Open/Share 读取成功。主代理随后提供 canonical helper SHA `f90ac495be960b089436526181b47291e471a3302ad3a1e6bc4bb8afa70d3053`；已核对 SHA 与签名证书 `e3f00b09bd7a02fda2af741f12ce48313ac6f98325650b5e8b2f981eb0f74ed1`，`install -r --no-streaming` 成功，未使用 `-g`。因随后 App UI ANR，未用此 canonical SHA 再做 receipt；helper 已卸载。
- FGS 正常 Stop 后 runc/Node 消失、3080 不监听、runc list 为空。之后在通知显示 `Starting local DSH…` 时快速点 Stop，UI 回到 Stopped，runc/Node/3080 消失且 runc list 为空。再次 UI Start 后 RootReady：runc UID 0、Node UID 0、3080 LISTEN；通知 Stop 清理通过，cgroup 与 `bridge.json` 均移除。为验证 canonical helper receipt 又从 UI Start；00:56:07 `LauncherMist` 出现 Input dispatching timed out ANR，00:56:20 `system` 的 `PointerEventDispatcher0` 超时。Wait 曾返回通知 shade，但 Stop 未生效；当前 5581 boot=1，App PID 2099，runc PID 6297、Node PID 6318 UID 0，cgroup `/dsh-4b0ecf1b-c86`，3080 LISTEN，`bridge.json` 存在，UI 仍显示 `Process system isn't responding`。最终 UI Stop 未完成；测试目录/cache 已删除，helper 已卸载，candidate 63 与 UID/policy 保持。
- 执行过程中曾有一次只读 `adb-dsh install -h` 未带 `-s`，因多设备而立即返回 `more than one device/emulator`，没有触发设备操作；所有实际设备读写均使用 wrapper 与 `-s 127.0.0.1:5581`，未操作其它设备。
## ANR triage and recovery（2026-11-04）

- 5581 只读确认 `ro.boot.qemu.avd_name=dsh-su-magisk-candidate62`、API36、boot complete。上次 FGS Stop 未生效时 App PID 2099 的 RootReady engine 仍在运行；此后只对这个 Magisk AVD 执行了正常关闭和保留数据的重启。
- `dumpsys activity lastanr` 的 system 记录为 `PointerEventDispatcher0` 的 MotionEvent input dispatch timeout，前台 Activity 为 `LauncherMist`。ANR trace 的 DSH App PID 2099 main thread停在 native `ConditionVariable::WaitHoldingLocks` / `artJniMethodEnd` / `BLASTBufferQueue.mergeWithNextTransaction`；system_server main thread在 `MessageQueue.nativePollOnce`。trace 未含独立 `PointerEventDispatcher0` thread stack，系统的具体超时来源以 lastanr reason 记录。筛选摘要与三个 trace SHA256 位于 `/home/rakan/dev/avd/tasks/magisk-candidate63/anr-triage-limited.txt`。
- 宿主快照：32 logical CPU，load `10.18, 10.30, 8.78`，available RAM 20 GiB，swap 使用 134 MiB，`/home/rakan/dev/avd` 可用 365 GiB；CPU PSI `some avg10=1.02`、`full avg10=0`，memory/io PSI full 均为 0，未显示全局资源耗尽。
- 通知 Stop 一次未能停止 engine。`adb-dsh -s 127.0.0.1:5581 emu kill` 返回错误，设备仍在线；随后经 paired emulator console `127.0.0.1:5580` 认证并发送标准 `kill`，console 接受，5580/5581 关闭，原 userdata 与 encryption key 无 holder。未 wipe、未重建 userdata。
- 首次恢复启动因 `ANDROID_AVD_HOME` 指到 alias 子目录而未找到 `.ini`，未启动 QEMU。改为 `/home/rakan/dev/avd` 并设置 SDK root `/home/rakan/dev/android-sdk` 后，以临时 user unit `magisk-candidate62-recovery.service`（PID 390008）启动 profile alias，显式传入原 `/home/rakan/dev/avd/dsh-su-root-api36.avd/userdata-qemu.img` 和 `encryptionkey.img`，2 cores、2048 MB、lavapipe、无 snapshot load。当前 emulator 37.2.12.0、ADB serial `127.0.0.1:5581`、boot complete。
- 重启后 App `versionCode=11031063`、PID 1475、UID 10154；Magisk policy `10154=2`。从 Main 首次 RootReady 的 fallback 日志仍是 `/system/bin/su` NoShellException、`/debug_ramdisk/su` status 1；Node UID 0、cgroup `/dsh-c77a7f5b-63d`，`127.0.0.1:3080` LISTEN。点 FGS 通知 Stop 后 App 显示 Stopped，runc/Node PID 消失、3080 不监听、cgroup 与 `bridge.json` 移除。之前残留的 stopped runc state `dsh-4b0ecf1b-c86` 已删除；runc list 为空。App PID 1475、Magisk policy 2 保留，emulator unit active，VM 保持 boot。
- ANR 期间曾查询 `systemctl --user list-units`，输出包含一个无关 Next63 unit 的完整 ExecStart 行；没有对此 unit 执行操作。此前一次只读 ADB help 命令也漏了 `-s`，因多设备返回错误，均未触发其他设备操作。
## Candidate 64 release fresh-grant slice (2026-11-04)

- Target APK `/home/rakan/projects/dsh-Su-worktrees/root-autogrants-next/app/build/lab-artifacts/dsh-su-x86_64-release-vc11031064-1.0.9-internal.6-59e19d6686f1dea33fadda956ec31dab23ce7d859f9f8f97f112783d25667338.apk`; SHA256 `59e19d6686f1dea33fadda956ec31dab23ce7d859f9f8f97f112783d25667338`; signer certificate SHA256 `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`, APK v2/v3 verified. Device `127.0.0.1:5581` was booted on the existing Magisk userdata; candidate 63 package `io.github.rakanrkk.dsh_su` was stopped, UID 10154, Magisk policy 2.
- Fresh pre-replacement permission state: `POST_NOTIFICATIONS`, `RECORD_AUDIO`, and `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` show granted=true in package dump; `REQUEST_INSTALL_PACKAGES` app-op is Default mode `default`; own accessibility component `io.github.rakanrkk.dsh_su/io.github.ccch1mneyyy.dsh_app.phone.a11y.PhoneA11yService` is the sole enabled component and `accessibility_enabled=1`; no own package match in `dumpsys deviceidle whitelist`. Read these before uninstalling v63. No permission/app-op was manually changed. Guest `ss` could not open netlink; `/proc/net/tcp` showed no 3080 listener and process listing showed no runc/Node.

### Candidate 64 runtime result and emulator exits (2026-11-04)

- Release 64 installed successfully after uninstalling only DSH 63; package `io.github.rakanrkk.dsh_su`, `versionCode=11031064`, `versionName=1.0.9-internal.6`, new UID 10155. No source/Git changes. Fresh post-install state before any permission action: notification and microphone runtime permissions `granted=false`; `REQUEST_INSTALL_PACKAGES` app-op Default; `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` manifest permission `granted=true`, but no DSH row in device-idle whitelist; accessibility global setting 0 and no own component. The app's initial notification runtime prompt was dismissed with Back, not granted. The onboarding selected “This phone”; selected permissions were skipped and sign-in was deferred.
- First local installation screen said “Installation incomplete / Couldn't extract files”; its app log reported `unpacking runtime r12-dsh0.2.1-rc.4-node24.22.1-ubuntu24.04.5-1dbb68f62db9 (x86_64)` followed by `install failed: no root shell`. Magisk 31.1 Superuser list initially had no requesting apps. In Magisk Manager's Grant Superuser list, DSH SU (`io.github.rakanrkk.dsh_su`, UID 10155) alone was enabled; Shell remained unchecked. Reopening DSH and tapping Retry once ended with the emulator process crashing before a result could be read. The readback fixture `grants-readback64.jar` (SHA256 `8e49765cf8e56c289133eef3b9f0852f50e87942f2ddd5f60fb42100200ef486`) was pushed to `/data/local/tmp/grants-readback64.jar` and chmod 0444. Invocation through ADB shell `su` was denied because Shell was intentionally not authorized; no runtime/API readback ran.
- Emulator launch findings: installed SDK executable is 37.2.13.0, not the previously recorded 37.2.12.0. Launching 37.2.13 without a Qt platform failed with `Could not load the Qt platform plugin "xcb"`. With `QT_QPA_PLATFORM=offscreen`, it booted. A first `lavapipe` run exited `SIGILL`; a `swiftshader_indirect` run booted and reached Main, then exited `SIGSEGV` after the DSH Retry path (systemd reported 3.1 GiB memory peak). A locally retained 37.2.12.0 binary also booted, then exited `SIGILL` after opening DSH. Host snapshots during these attempts showed 20-24 GiB available memory and no memory-pressure full stalls. Emulator stderr repeatedly logged inability to connect to ADB daemon on TCP 5037; wrapper ADB remained on `/tmp/dsh-su-adb.sock`, with no server restart. No 5037 listener was started.
- Final state at this checkpoint: QEMU unit `magisk-candidate64-release-3712` failed with signal 4 (`SIGILL`); 5581 is offline. The DSH engine never reached a verified RootReady state, and no post-crash guest cleanup/status can be confirmed while offline. Candidate 64 remains installed in the existing Magisk userdata; Magisk Manager authorization was applied only to DSH SU. The pushed readback jar remains in guest `/data/local/tmp` pending a safe connected cleanup.

- Closeout after the crash: restarted the same userdata once with the retained Emulator 37.2.12.0 binary, kept DSH unopened, and confirmed boot complete on `127.0.0.1:5581`. Package remains `11031064`, UID 10155; notification and microphone remain `granted=false`. `ps` found no runc/Node, `/proc/net/tcp` had no 3080 entry, and no `/sys/fs/cgroup/dsh-*` remained. Removed `/data/local/tmp/grants-readback64.jar` and `/sdcard/grants64-window.xml`. Emulator unit `magisk-candidate64-closeout` remains active; the guest is warm with engine stopped. Candidate 64 root startup and all five post-root permission readbacks remain unverified because emulator processes crashed on the DSH installation/retry path.

### Emulator signal timeline index
Exact UTC/local timestamps, unit PIDs, versions, exit signals, final guest actions, and PID-scoped core checks for the candidate 64 attempts are recorded in [emulator-signal-index-20261104.txt](/home/rakan/dev/avd/tasks/magisk-candidate64/emulator-signal-index-20261104.txt). No core was found for any owned failed QEMU PID, so no core was copied. Current warm closeout is unit PID 421003 on Emulator 37.2.12.0, boot complete, engine stopped.

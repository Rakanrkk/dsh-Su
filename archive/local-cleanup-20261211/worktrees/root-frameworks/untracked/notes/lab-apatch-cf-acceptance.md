# lab-apatch-cf-acceptance

## 2026-11-03 baseline CF Android14
- 目标 ADB serial `127.0.0.1:6520`；`adb connect` 成功，`get-state=device`。三 props：`init.svc.adbd=running`、`init.svc.surfaceflinger=running`、`sys.boot_completed=`。
- fingerprint `generic/aosp_cf_arm64_phone/vsoc_arm64:14/UP1A.231105.001.b64f1918/16571446:userdebug/test-keys`。`cvd_internal_status -print` 报 `cvd-1 status=Running`。
- 6520 事实：systemd `cf-apatch-boot1.service` active，main PID `launch_cvd`；`socket_vsock_proxy --server_fd=42 --client_vsock_port=5555 --client_vsock_id=3 --label=adb`；监听 6520 inode 与 `/proc/net/tcp` 对应。7520 是 fastboot proxy，不作为 ADB。
- baseline 未完成 boot：SystemServer main 线程在 `DisplayManagerService.<init>` 等待 SF；SF PID 438 在 `HWComposer` `createClient` binder 阻塞；composer ranchu PID 403 binder 线程在 `ComposerClient::init` 里经 `DeviceConfigHelper::Get` 从 vsock 读 protobuf。watchdog ANR 已拉取 `/tmp/apatch-cf-anr`（host 临时）。
- 图形配置：launcher 实际 `--gpu_mode=guest_swiftshader --console=true --enable_audio=false`；QEMU 使用 virtio-gpu、AC97 audiodev=none；composer HAL 为 `composer3-service.ranchu`，gralloc 为 minigbm。
- `adb root` 可用，shell context `u:r:su:s0`、UID 0；这是 Android14 userdebug 的标准 adbd 提权，不改变 VM/kernel。
- `adb-check.sh` 已从硬编码 7520 改为 scoped 6520；无连接时 connect 后只对目标 serial 读取。新脚本 SHA256 `fed7368a7f9b41ef61517ed976f9864da56c2aa8f23c10de3c1267458fcabef6`。

## 2026-11-03 KP artifact
- `apatch-kernel-artifact/Image-patched` size 36075024，SHA256 `aa80d745db4879adc461d22187de30e88db14b5b9f0e0dee5c1f02c1f9a354c9`；`kptools-info.txt=d09`。
- 原 baseline Image size 35777024，SHA256 `13b0363c30c6f50c3b506a6f870ebb076c5aab900df12f8645c9cd8c52296a53`。
- 下一步：仍先解决/复验 baseline boot 完成条件，再由本 owner 用 CVD `--kernel_path` 启动新 instance；不改原始 guest images。

## 2026-11-03 协作记录
- 长时间只读测量需要在有区分度的节点用 `send_message` 中途同步，不能只等最终结果；本轮 18 分钟未反馈导致 root 误判测量未开始。
- 授权撤销后未执行新的设备/VM操作；只读证据包在 `/tmp/tmp.GI7hFyI7Bg`，ANR 在 `/tmp/apatch-cf-anr`。

## 2026-11-03 21:13：静态移动网络接口恢复
- 启动前 cf-apatch-boot1 已停止，6520/7520 无监听，配置指定的 cvd-mtap-01 不存在；此 WSL 镜像未安装 Cuttlefish host-resources 包或服务。
- 对照 Cuttlefish 自带 host-resources 脚本与静态资源测试，按其参数仅创建 cvd-mtap-01 TAP：vnet header、cvdnetwork 组、192.168.97.1/30。通过临时 systemd unit cf-apatch-mobile-tap-setup 和 CAP_NET_ADMIN 建立；未创建 bridge，也未改转发、路由、nftables 或其他接口。脚本位于 /home/rakan/dev/avd/tasks/apatch-cf-boot-cli/setup-mobile-tap.sh。
- 仅重启 cf-apatch-boot1，当前实例目录为 /home/rakan/dev/avd/profiles/apatch/cf-16571446/run-20261103T131332Z。config_server 已成功记录 guest 192.168.97.2、网关 192.168.97.1、广播 192.168.97.3、前缀 30、DNS 8.8.8.8，原网络配置读取故障已消除。
- 21:17 时 unit 仍运行且 logcat 持续更新。共享 ADB 5037 当时无监听；未启动或重启共享 ADB。Android sys.boot_completed 与 APatch app root 尚待 ADB owner 验证。
- 21:23 时 logcat 已记录 init 处理 sys.boot_completed=1，Android 启动完成；ADB 属性读取仍待恢复共享 ADB。实例 6520 监听，5037/5039 均无监听。

## 2026-11-03 21:26：KernelPatch 实例启动
- 基线 run-20261103T131332Z 的 logcat 于 21:22 记录 sys.boot_completed=1；只停止并重启本实验的 cf-apatch-boot1 unit。
- 使用独立脚本 launch-patched.sh 和 launch-inner-patched.sh，以 Cuttlefish 官方 kernel_path 覆盖启动；补丁镜像 SHA256 校验通过：aa80d745db4879adc461d22187de30e88db14b5b9f0e0dee5c1f02c1f9a354c9。
- 新实例 run-20261103T132613Z 已启动，6520/7520 监听，cvd-mtap-01 由 QEMU 打开并 UP；config_server 再次成功读取 192.168.97.1/30。新实例 Android 尚在启动，未验证 uname、APatch 管理器或 App UID root。共享 ADB 5037 仍未恢复。
- 21:26 的 patched run 控制台报告 Linux 6.1.172-android14-11-g4538f521463f-ab16467005 和 KP KernelPatch Version d09，证明 CVD kernel_path 实际引导已打补丁的内核；启动生成了该实例自己的 boot_repacked.img。APatch app 级授权仍未验证。

## 2026-11-04：dsh-Su 63 ARM64 / APatch 11282 实际 root 首轮验收
- 设备：本实验 Cuttlefish Android 14，ADB serial 127.0.0.1:6520；仅使用 unit cf-apatch-boot1 的 patched run-20261103T132613Z。KernelPatch 镜像启动时报告版本 d09。
- 官方 APatch Manager APK package me.bmax.apatch、versionCode 11282、versionName e8e4651，SHA256 d6bf0dbcab95fb9a3aa111c35efd945267bcce3a41377c3297c3c1a9eab421a5。Manager 显示 KernelPatch Working / Full；通过 Manager 官方 AndroidPatch Install 流程安装后，su -c /data/adb/ap/bin/apd -V 返回 apd 11282，/data/adb/ap/bin/apd 链接到 /data/adb/apd。
- Manager Settings 中开启 Legacy su compatibility；Superuser 列表显示 DSH SU package io.github.rakanrkk.dsh_su、UID 10110 已授权。
- dsh-Su 63 APK：versionCode 11031063、versionName 1.0.9-internal.5、SHA256 a970eb692c450721ca738ca53bb29d3e3085f714a2f70b2bd7617df3556c34cf。same package UID 10110 升级安装。正常启动 Main 后，Android dumpsys 显示 DshService 在 UID 10110 且 startForegroundCount=1。
- 实际 root 进程证据：runc PID 7971，/data/user/0/io.github.rakanrkk.dsh_su/files/runc/runc，UID 0；Node PID 7993 和 8033，/opt/node/bin/node，UID 0，位于独立 cgroup dsh-9e041538-55b。以 Android root shell 读取监听确认 127.0.0.1:3080 LISTEN。该结果来自普通 dsh-Su Main 的 APatch su / RootService 启动链，不是 adbd UID。
- 当前通过 Main 启动本机引擎，RootService/runc/Node/3080 均存活。Phone MCP 工具、Host Android 设备挂载、Node HTTPS、UI Stop 后资源清理尚未在 63 上验收。
- 旧候选 62 在 AndroidPatch 安装前的 libsu 日志把异常类名混淆成 v00；APK mapping 将其映射为 com.topjohnwu.superuser.NoShellException。安装 AndroidPatch、授权 DSH UID、开启 Legacy su compatibility 并 force-stop 后，实际 root 链已建立。

## 2026-11-04: APatch63 第二阶段深验
- 目标仍为 Cuttlefish ADB `127.0.0.1:6520`，APK `1.0.9-internal.5` SHA256 `a970eb692c450721ca738ca53bb29d3e3085f714a2f70b2bd7617df3556c34cf`，Android app UID `10110`。APatch Manager 中 DSH UID 已授权；Legacy su compatibility 当前为 On。本轮未切换该项；历史记录显示首次成功链路在启用该项后建立，旧 62 日志曾出现 `NoShellException`，但本轮没有另行采集 toggle-off 的直接读数。
- 普通 Main 运行时，DshService 以 UID `10110` 前台运行；runc PID `7971`、Node PID `7993` 和 `8033` 为 UID 0，统一 cgroup 为 `dsh-9e041538-55b`；`/proc/7993/root/dev/ptmx` 存在。引擎页读回 DSH `0.2.1-rc.4`、Node.js `v24.22.1`、`Running · 127.0.0.1:3080`，日志记录启动方式 `runc-mountns`。
- DSH 设置显示 Phone control 为 On，Android `PhoneA11yService` 已绑定。通过应用内只读请求尝试让 Flash 模型调用 Phone MCP screen/apps；页面返回 `No DeepSeek API key yet`，未发生 MCP `tools/call`，因此本次不能记作 Phone MCP 工具验收。未输出或改动任何 API key。
- Node 进程的 `/proc/7993/mountinfo` 未见 `/storage`、`/sdcard`、`/mnt` 或 `/media` 挂载；其 root 下 `/sdcard` 与 `/storage` 不存在，`/dev/ptmx` 存在。Android 共享存储挂载、应用内 PTY 分配以及 Node DNS/HTTPS 请求未完成运行态验证；本轮未安装文件接收器。
- 通过应用 UI `Settings → Local engine → Stop` 并确认停止。停止后 DSH 前台服务、runc/Node 进程及 3080 LISTEN 均消失；检查时仅见 3080 连接的 TCP TIME_WAIT 项。`LauncherMist` Activity 仍在前台，PhoneA11yService 仍绑定；ADB 设备与 Cuttlefish VM 保持在线。
## 2026-11-04: APatch63 Phone MCP、PTY、宿主存储与网络切片
- 设备仍为 APatch Cuttlefish Android 14，ADB `127.0.0.1:6520`；dsh-Su APK SHA256 `a970eb692c450721ca738ca53bb29d3e3085f714a2f70b2bd7617df3556c34cf`，app UID `10110`。APatch 11282 对该 UID 的授权保留，Legacy su compatibility 保持 On，本轮未切换。
- 从应用 Permissions 页读取 Phone storage 开关为 Off，按该页提示切为 On；正常通过应用 Start 启动引擎后，DSH Terminal 中从 `/sdcard/Download/dsh-su-apatch-smoke/` 读取并执行三份 probe。Android Node PID `9291` 为 UID 0、cgroup `dsh-48d7637d-fa1`，其 mountinfo 显示 `/sdcard` FUSE、`/storage` tmpfs、`/storage/emulated` FUSE 与一个可移除存储 FUSE 挂载；测试脚本成功从 `/sdcard` 加载，宿主存储挂载与文件读取均实测通过。
- 真实 MCP SDK `Client` / `StdioClientTransport` 连接本机 `/opt/dsh-app/phone/relay.cjs`，完成 `tools/list` 与只读 `apps`、`screen` 两次 `tools/call`。`connected=true`；工具名为 `apps`, `open`, `intent`, `notify`, `clipboard`, `screen`, `collect`, `tap`, `type`, `scroll`, `key`, `tap_xy`, `handoff`。`apps` 与 `screen` 均 `isError=false`，文本字节数分别为 570 与 328；token 未读取或打印。
- 修正：本节 MCP 记录只保留工具列表、`isError` 和响应字节数，没有核对 `apps`/`screen` 返回体语义；因此 63 的这两项不记为语义验收通过。64 的实际应用列表和屏幕节点结果见后文。
- `node-pty` native 模块实际加载成功；`spawnSync` 下 `getprop`、`cmd package path`、`pm path`、`service list` 均 exitCode 0；真实 PTY 执行 `/system/bin/getprop ro.build.version.sdk` 返回 exitCode 0、值 `34`。运行时 Node 为 `v24.22.1`。
- Node 网络探针访问 `example.com`：`dns_error=EAI_AGAIN`，HTTPS 请求失败并返回 `https_error=23`。该运行态的 DNS 与 HTTPS 外连未通过。
- 应用引擎页显示 DSH `0.2.1-rc.4`、`Running · 127.0.0.1:3080`；随后经应用 `Settings → Local engine → Stop` 确认停止。最终 ADB 仍为 `device`、boot_completed 为 `1`、Cuttlefish unit active、`LauncherMist` 仍在前台；无 runc/Node 进程、无 dsh cgroup、无 3080 LISTEN。测试目录中的三份 probe 与屏幕临时截图已清理；Phone storage 开关仍保持 On。
## 2026-11-04: APatch63 Android/Node DNS 与 HTTPS 故障归因
- WSL 宿主对照：`/etc/resolv.conf` 使用 `10.255.255.254`；`getent ahosts example.com` 返回 `104.20.23.154`，`curl https://example.com/` 返回 HTTP 200。
- Android ConnectivityService 的 Cuttlefish mobile network 为 `192.168.97.2/30`，默认路由经 `192.168.97.1`，DNS `8.8.8.8`。Android `ping 192.168.97.1` 成功；`ping 1.1.1.1` 0/1 回复，`ping example.com` 为 `unknown host`；WebView 打开同一 URL 显示 `net::ERR_NAME_NOT_RESOLVED`。
- 当前 Cuttlefish instance config `mobile_bridge_name=cvd-mbr-01`、`mobile_tap_name=cvd-mtap-01`、`ril_dns=8.8.8.8`。该实例 `launcher.log` 的 config_server 下发 `192.168.97.2`、gateway `192.168.97.1`、broadcast `192.168.97.3`、prefix `/30`、DNS `8.8.8.8`；QEMU `hostnet0` 直接连接 `cvd-mtap-01` TAP。TAP UP 且持有 `192.168.97.1/30`，没有 bridge master。该实例的 `setup-mobile-tap.sh` 只创建 TAP、设置地址并 bring UP。
- DSH 的 `GuestSetup` 从 Android `ConnectivityManager` 的 active `LinkProperties.dnsServers` 写入 guest `/etc/resolv.conf`；`DshRuncClient` 只创建 mount namespace，没有 network namespace。DSH Terminal 内 Node `v24.22.1` UID 0、cgroup `dsh-a4b5204e-bd0` 实测 `dns.getServers()` 和 `/etc/resolv.conf` 均为 `8.8.8.8`、`223.5.5.5`、`119.29.29.29`。`dns.lookup('example.com')` 报 `EAI_AGAIN`、errno `-3001`、syscall `getaddrinfo`；HTTPS 探针报 `TimeoutError`、code `23`、message `The operation was aborted due to timeout`。该探针使用 `AbortSignal.timeout(10000)`，23 是该超时异常字段，不是 DNS errno。
- 宿主路由查询显示，从 `192.168.97.2` 入 `cvd-mtap-01` 到 `8.8.8.8` 的出接口为 `eth2`；IPv4 forwarding 和 tap forwarding 均为 1。`iptables` 的 IPv4 `FORWARD` 默认策略是 DROP，仅跳到 Docker 链，没有匹配该 TAP/子网的 accept 规则；`POSTROUTING` 的 iptables MASQUERADE 只覆盖 Docker 子网。WSL 自有 nft `WSLPOSTROUTING` 在 eth2 有通用 TCP/UDP MASQUERADE。Android 能 ping 到 TAP 网关、但外部 IPv4 不通，且系统 WebView 与 guest Node 均 DNS 失败，证据指向 TAP 的 IPv4 FORWARD 被主机过滤链丢弃；Node resolver 配置与 APatch root 链正常。
- 只做了只读检查；未修改路由、iptables/nft、CVD 配置、其他 VM 或 ADB。若要让该实例访问外网，最小候选是给该 `/30` 添加从 `cvd-mtap-01` 到 `eth2` 的 FORWARD allow，以及只允许已建立连接返回的反向规则，并让创建/清理受 `cf-apatch-boot1` 生命周期管理；作用范围仅为 `192.168.97.0/30`，不会更改默认路由或其他子网。该候选会写入主机 FORWARD 链，本轮没有实施。
- 通过 dsh-Su 引擎页正常 Stop 后，runc/Node、3080 LISTEN 与 dsh cgroup 均清理；ADB 仍为 `device`、Android boot_completed 为 `1`、`cf-apatch-boot1.service` active、Main Activity 仍在前台。诊断脚本和截图已删除。

## 2026-11-04: APatch63 CVD 转发规则与 DNS/HTTPS 复测
- 修改前基线及精确增删命令保存在私有证据目录 `/home/rakan/dev/avd/tasks/apatch-cf-forward-20261103T184900Z/`，目录权限 0700，证据文件权限 0600。
- 仅为 `cvd-mtap-01` / `192.168.97.2/32` 添加两条 IPv4 `FORWARD` 规则：出站到 `eth2` 允许 `NEW,ESTABLISHED,RELATED`，回程只允许 `ESTABLISHED,RELATED`；两条均带唯一 comment，最终 `iptables -C` 检查通过。默认 `FORWARD DROP`、既有 masquerade、默认路由和其它规则保持原值；未重启 CVD、ADB 或其它 VM。
- 规则生效后 Android ping `example.com` 成功解析为 `172.66.147.243`；对同一目标的 ICMP 无回包。Chromium WebView 打开 `https://example.com/` 并显示页面，Android 原生 DNS 与 HTTPS 路径通过。
- 通过 dsh-Su 63 普通 Main 启动后，在应用 Terminal 的 Node.js `v24.22.1` REPL 中运行 `dns.promises.lookup("example.com")`，返回地址 `172.66.147.243`、family 4；`fetch("https://example.com/")` 返回 HTTP 200。运行时 DSH `0.2.1-rc.4`，UID 10110 的普通 App 启动链启动 root Node，`127.0.0.1:3080` 成功监听。
- Cuttlefish TCG 首次启动约 4 分钟后进入 Running；runc 输出 `overlayfs ... not supported` 后仍继续并启动 Node。
- 随后通过 Settings → Local engine → Stop 正常停止；UI 显示 `Stopped`。检查仅有 UID 10110 的 DSH App 进程，runc、Node 和 RootService root 进程已退出；`/sys/fs/cgroup` 无 `dsh-*` 目录，3080 无 LISTEN。ADB `127.0.0.1:6520` 和 `cf-apatch-boot1.service` 保持在线。

## 2026-11-04：APatch64 ARM64 运行链与 Legacy OFF 对照

- 候选 APK 为 dsh-Su `1.0.9-internal.6`、versionCode `11031064`，SHA256 `e8329dfbba5e1de9c13e91b7de53cddc3a4550f7628219f6ff35d948ef6bad11`，源提交 `f5632ddae46d8b8bdc35f16e6f041aef712fb0cb`。APatch Manager 11282，包 `me.bmax.apatch`，UID `10108`；dsh-Su 包 `io.github.rakanrkk.dsh_su`，UID `10111`。KernelPatch 为 d09，Android 14 / API 34。
- 卸载 63 并刷新 Manager 的旧 UID 记录后，64 以新 UID 安装。Legacy su compatibility 为 On 时，授权前第一次引擎启动在 UI 显示 `Couldn’t extract files`；在 APatch Superuser 页仅授权 UID 10111 后，普通 Main Retry 成功，状态为 RootReady。实际 RootService/runc/Node 为 UID 0，监听 `127.0.0.1:3080`。
- 在普通 DSH Main 引擎运行期间，经 MCP SDK `Client`/`StdioClientTransport` 完成 `tools/list` 及 `apps`、`screen` 的实际 `tools/call`。`apps` 返回 15 个应用，含 DSH SU、APatch、Settings 和 WebView Browser Tester；`screen` 在 Android Settings 的 DSH SU App info 页面返回 10 个可读 UI 节点。
- `node-pty` 模块加载成功；PTY 实际执行 `/system/bin/getprop ro.build.version.sdk` 并读回 `34`。Node 为 `v24.22.1`；Node crypto、`example.com` DNS lookup 和 HTTPS `fetch` 均成功，HTTP 状态码 200。
- 在 DSH Settings 打开 Phone control 与 Access phone files 后，UID 0 Node 写入共享存储文本及含 NUL/无效 UTF-8 的二进制文件；Node 与 Android host 对文件计算的 SHA256 一致。DSH 原生 Files 页面未验证：本次没有 chat session，该页尚未进入。
- Legacy OFF 对照只改变 APatch Manager 的该开关；UID 10111 的 DSH Superuser grant 与 UID 2000 的 Shell grant 保持 On。force-stop DSH 后冷启动普通 Main 并点 Start engine，Local engine UI 显示 `Running · 127.0.0.1:3080`；实际 App UID 仍为 10111，RootService/runc/Node UID 0 链建立，状态为 RootReady。以 `su root /system/bin/sh -c ...` 调用只读平台权限回读工具，五项均为 true：`canRequestPackageInstalls`、`isIgnoringBatteryOptimizations`、`WRITE_SECURE_SETTINGS`、`POST_NOTIFICATIONS`、`RECORD_AUDIO`。这些项目在 RootReady 前读取为 false。`su -c` 曾返回 `invalid uid/gid '-c'`，原因是 APatch `su` 的参数格式为 `[WHO [COMMAND...]]`；按 `su root COMMAND...` 调用后读回成功。
- Legacy OFF 下经产品 Local engine 页点 Stop 并确认停止，UI 显示 `Stopped`。检查仅保留 UID 10111 的 DSH 主进程；RootService/runc/Node、`dsh-*` cgroup 与 3080 LISTEN 均消失。随后 30 秒内 6 次读回均为 `sys.boot_completed=1`、DSH App PID `15821` 存活、root task 进程为 0、3080 listener 为 0。当前实验机保留 Legacy OFF，后续默认基线不要求打开该项。
- APatch CVD 专属 `cvd-mtap-01` 与 `192.168.97.2/32` 到 `eth2` 的两条精确 FORWARD 规则仍在；本轮未改转发规则。64 的临时共享存储样例、探针脚本、JSON 和屏幕 XML 已从 guest 删除。私有验收材料位于 `/home/rakan/dev/avd/tasks/apatch64-cf-acceptance-20261103T213454Z/`：`mcp-raw.json` SHA256 `c536ac64ee4b49c7a7520a473260962b15ad7935a35565b20dfc05616af84629`，`runtime-probes.json` SHA256 `f67d1b9231e4cdce42479bb6a4e5754ff392a3a81b2a5fb7d8563fe6ace8f765`；只读 API 回读工具 `grants-readback64.jar` SHA256 `8e49765cf8e56c289133eef3b9f0852f50e87942f2ddd5f60fb42100200ef486`。宿主截图 `C:\Users\Charm\Documents\ChatGPT\dsh-go\apatch-manager.png` SHA256 `080D47403C920B153D8CDCA04F7D7A427FE6C1A83C81E49AC8597EC2FCF0092D` 保留在原处；Windows 删除操作被自动审批以 `blocked by policy` 拒绝。

## 2026-11-04：APatch65 ARM64 fresh local 首启

- 65 APK SHA256 `99ede20441f9d79a3c8b21d068ee28c8861774c78a0f5b242d00615431650ddf`，versionCode `11040652`、`1.0.9-internal.7`、arm64-v8a，源提交 `88c1e50039cac2160d8c67ae6f2d58f1289816bb`；证书摘要与 release metadata 一致。APatch Manager 11282、KernelPatch d09、Android 14/API34；APatch Legacy su compatibility 保持 Off。
- 卸载64后 fresh install 成功，DSH 包 `io.github.rakanrkk.dsh_su` 分配 UID `10112`，Manager UID 为 `10108`。Manager 中原 UID `10111` 的旧 DSH 记录保持关闭；Shell `com.android.shell` UID `2000` 已核对恢复为 On；未将旧 UID 当作65授权。
- 首次 Main 设置前，五项平台 API 读回均为 false：`canRequestPackageInstalls`、`isIgnoringBatteryOptimizations`、`WRITE_SECURE_SETTINGS`、`POST_NOTIFICATIONS`、`RECORD_AUDIO`。NotificationManager 的包专属 AppSettings 没有 NotificationChannel；该包没有活动通知。首次运行页的匿名统计开关默认打开，本轮在点击 Start 前关闭。Step 1 默认选中 `This phone`（750 MB storage、300 MB memory），`Remote host` 可选但未选。
- 初次本地运行时 Setup 页面显示 `Installation incomplete`、`Couldn’t extract files`，并提供 `Retry` 与 `Use a remote host instead`。未显示 Android 通知权限弹窗或“Root required”文案。点一次 Retry 后仍回到相同错误状态；无 DshService/RootService、runc、Node、dsh cgroup、3080 LISTEN 或该包活动通知。
- Manager 列表经重开刷新后，旧 DSH UID `10111` 仍为 Off，Shell UID `2000` 为 On；尚未出现独立 UID `10112` 的授权项，因此没有授予新安装的 DSH。
- 冻结源码 `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/PrivilegedCommands.kt` 为所有 `suEntries` 生成 `su -c <command>`。APatch Legacy Off 的语法是 `su [WHO [COMMAND...]]`；同一 Manager/Legacy 状态下先前实测 `su -c` 返回 `invalid uid/gid '-c'`。`RootProcess` 会排空 stderr 并把启动失败映射为固定错误码，因此 App 只呈现通用解包错误，也未在 Manager 中形成 UID10112授权请求。该证据与命令参数不兼容相符；65 在 Legacy Off 下未通过 RootStarter 首启，未进入 RootReady或后续能力验收。
- 设备仍为 boot_completed=1、ADB `127.0.0.1:6520` 在线；65保持安装，Legacy Off、Shell授权及两条本 CVD TAP 转发规则保留。private evidence：`/home/rakan/dev/avd/tasks/apatch65-cf-acceptance-20261104T000327Z/EVIDENCE.md`，SHA256 `bc4c472ee8209c49c6cfe2d97ce56d6b888628b1193e79503f195970a2285a6a`。

### APD parser 与设备实际 su 路径

- 更正：官方 APD 11282 源码 `apd/src/apd.rs`（commit `e8e4651c16fb5075882a25813c8732285fdb3505`）支持 `-c/--command`，见私有审计记录 `legacy-11282.md:79-86`。前文将 `invalid uid/gid '-c'` 归因于 APD parser 的判断撤回。此 guest 为 `userdebug`；ADB shell 的 `which su` 指向 `/system/xbin/su`，文件 SHA256 `abb8c9fdaeb5fc5962f654852582748f7290cf9912ca028a8bc7421e9c09961f`，而 `/system/bin/su` 与 `/debug_ramdisk/su` 不存在。APD 是另一文件 `/data/adb/apd`，version `apd 11282`，SHA256 `f6004da5032ea5f35f6c4e49e9f24054b3fa33fc0204ac45936eeec22a2d3fc8`，`/data/adb/ap/bin/apd` 链接到该文件。shell解析路径与 app 的 ProcessBuilder 路径、KernelPatch 实际 dispatch 不是同一观测；app 实际命中哪个 executable 当前未知，不能凭旧错误断言 APD 不支持 `-c`。

## 2026-11-04: APatch66 ARM64 Legacy OFF root-startup core

- Cuttlefish Android 14 / API 34，KernelPatch 0.13.9、APD 11282。dsh-Su `1.0.9-internal.8` / versionCode `11040922`，ABI `arm64-v8a`，APK SHA256 `ca5bd110809b5d278d0c4e4ab09ad8f4b374e1e0b44d5a420333a084ae0dfe62`，签名摘要 `d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`。
- Fresh install 分配 DSH UID `10113`，Manager UID `10108`。Legacy su compatibility 保持 Off，Shell UID `2000` 保持 On。Manager force-stop 前 PID `19014` / UID `10108`，force-stop 后 PID 消失；重开 PID `20670` / UID `10108`。Superuser Refresh 后 DSH 授权行显示 UID `10113`，与 PackageManager 当前包 UID 一致并保持 On。
- 未授权 fresh 启动先显示 `Installation incomplete · Authorization required`。授权 UID `10113` 后点 Retry，runtime 准备完成，向导进入主界面 `New chat · This phone`。整个向导没有连接服务或输入 API key。
- 主界面运行时 DshService 以 UID `10113` 前台运行，`startForegroundCount=1`。真实 `/proc` 身份读回：runc PID `19566`、UID `0`、exe `/data/user/0/io.github.rakanrkk.dsh_su/files/runc/runc`；Node PID `19588`、UID `0`、exe `/opt/node/bin/node`，cgroup `dsh-907d3eea-43c`。Root UID shell `toybox netstat -ltn` 显示 `127.0.0.1:3080 LISTEN`。
- Root runtime 建立后，PackageManager/PowerManager 回读五项均为 true：`canRequestPackageInstalls`、`ignoresBatteryOptimizations`、`WRITE_SECURE_SETTINGS`、`POST_NOTIFICATIONS`、`RECORD_AUDIO`。fresh 首启时 `canRequestPackageInstalls()` 的只读 helper 抛 `SecurityException`，其 manifest permission 为 false；其余四项为 false。

## 2026-11-04: APatch67 ARM64 install-r follow-up

- dsh-Su `1.0.9-internal.9` / versionCode `11041140`，ABI `arm64-v8a`，APK SHA256 `d822d3c6e7c9dc4bafb8134f8f7c45305b7996d476187c564f7ee4527a6d3146`，签名摘要与66相同。官方 `adb install -r` 升级成功，PackageManager UID 保持 `10113`，firstInstallTime 未变；APatch Superuser 刷新后 UID `10113` 授权仍为 On，UID `10112` 为 Off，Shell UID `2000` 为 On，Legacy su compatibility 为 Off。
- 升级前通过 DSH Settings → This phone's engine → Stop → confirm 停止66。30秒复查中 DshService、runc、Node、`dsh-*` cgroup 与 `127.0.0.1:3080` 均不存在，`sys.boot_completed=1`，Cuttlefish 保持在线。
- 67 安装后普通启动及一次 force-stop 后冷启动均停在 DSH splash。最新 Activity 为 `LauncherMist`；进程以 UID `10113` 存活并在 `do_epoll_wait` 等待。进程日志只有 splash handoff 与渲染警告，没有 RootStarter / RootProcess 异常。未出现 DshService、runc、Node 或 `3080` listener，RootReady、产品 Terminal、DNS/HTTPS、MCP 与 Stop 尚未完成。

### APatch67 ARM64 splash first-frame diagnostic

- 2026-11-04 同一台 CVD 上仅对已授权的 `127.0.0.1:6520` 执行一次 HOME→resume 截图诊断；未改 GPU、SDK、Root 或授权。`am start` 调用从 1793768537582 ms 到 1793768539279 ms，耗时 1697 ms。首张截图在 1793768547526 ms，即调用开始后 9944 ms；第二张在 1793768563150 ms，即调用开始后 25568 ms。两张截图均仍显示 DSH 图标 splash。
- 当前 Activity 为 `io.github.ccch1mneyyy.dsh_app.LauncherMist`，PID 21931、UID 10113、exe `/system/bin/app_process64`、cgroup `/uid_10113/pid_21931`。WindowManager 中应用窗口 owner UID 10113、请求尺寸 720×1280 且 `mHaveFrame=true`，但 Surface 为 `[0,0][0,0]`；同时仍有 `SnapshotStartingWindow`，SurfaceFlinger 列出 app 的 SurfaceView layers。由此不能确认 Flutter 首帧已绘制。
- PID-only 日志记录 Flutter Impeller Vulkan/SwiftShader 初始化及 ANGLE/OpenGLRenderer 警告；Choreographer 有 241、54、32、1814、97、368 帧跳过，出现最长约 8194 ms 的 Davey frame 记录。未见 Dart exception、FATAL 或 ANR。此时 `do_epoll_wait` 是进程等待状态，不单独作为挂死证据。
- DshService、RootService、runc、Node、`dsh-*` cgroup 和 3080 listener 均未出现；Root bootstrap 尚未启动。私有截图及 PID 日志路径、精确测量值记录在 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json`，PID 日志 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-pid21931.log` 为 mode 0600。

- 后续同一 PID `21931`、UID `10113` 进行 120 秒有界观察，每 30 秒采样，共 5 点；未 force-stop、清数据、改 grant 或更改渲染/Root 配置。PID、exe `/system/bin/app_process64`、cgroup `/uid_10113/pid_21931` 保持一致。user CPU ticks 从 128043 增至 141640，system ticks 从 12426 增至 13740；WindowManager layout sequence 从 4571 增至 4601。窗口持续请求 720×1280、`mHaveFrame=true`，起始与结束 Surface 均为 `[0,0][0,0]`。5 张截图均仍显示品牌 splash；Flutter 初始化存在，观察区间内 PID-only 日志无 Dart/Flutter error、FATAL、ANR 或 Root bootstrap 标记。
- 该进程在观察窗内有持续 CPU 和窗口布局活动，故不按“无 CPU 进展的死锁”或 Root 授权失败定性；但 Flutter 首帧仍无证据、Root bootstrap 未启动。需要应用级安全诊断标记才能定位 `settings/runtime/prefsLoaded` 等 loaded 门槛；当前没有足够数据把等待点归到具体 Future。
- 分点数据、截图 SHA 与路径见私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-watch120.json`；总 checkpoint 已更新于 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json`。
- 对当前应用 PID 21931（UID 10113、`/system/bin/app_process64`）执行只读 `debuggerd -b` 成功；仅保留数字 TID、native symbol frame、库名、PC 和可用 BuildID，没有保存原始 dump、线程名、cmdline 或环境。46 个 TID 共解析 491 条 frame。与前后每线程 CPU tick 读数对照，增量最高的 TID 21964/21965 栈顶均在匿名 `swiftshader_jit` 映射（PC `0x134`，无 BuildID）；主 ActivityThread TID 21931 栈在 `__epoll_pwait`→Android MessageQueue/Looper；TID 21966 的栈在 `vulkan.pastel.so` 队列条件等待。
- 结合此前 PID 日志中的 Flutter Impeller Vulkan、ANGLE SwiftShader renderer，当前 CPU 活动更指向 SwiftShader JIT 渲染工作；没有证据表明主线程正在忙等 Dart Future 或平台 channel。Flutter engine 本身符号不完整，匿名 JIT 帧无 BuildID，无法据此确定具体 Dart `loaded` 门槛或 shader 函数。Root bootstrap 仍未启动，app surface 仍为 0×0。
- 过滤后的 TID 栈证据位于私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-debuggerd-stackmap.json`；完整阶段 checkpoint 为 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json`。
## APatch67 ARM64 单包正常重启与图形诊断

- 2026-11-04 仅对包 `io.github.rakanrkk.dsh_su` 执行 force-stop，再显式正常启动 `LauncherMist`；未清 data、未改授权或 GPU。`am start -W` 返回 `Status: ok`，调用耗时 37440 ms，ActivityManager 的 `TotalTime` 为 35193 ms、`WaitTime` 为 35371 ms。返回后 30/60/120 秒采样均为 PID 22721、UID 10113、`/system/bin/app_process64`、cgroup `/uid_10113/pid_22721`。
- 三个采样点均为 `LauncherMist` topResumed，窗口请求 720×1280 且 `mHaveFrame=true`，Surface `[0,0][0,0]`；截图都显示 DSH 图标 splash。PID 日志中可见 Impeller Vulkan 与 SwiftShader renderer，66 条 renderer warnings，无 Dart/Flutter error、ANR 或 Root bootstrap 标记；`DshLaunch` splash handoff 计数为 0。120 秒采样的进程 CPU ticks 高于 30 秒采样，主 UI 未恢复，DshService/RootService/runc/Node/3080 未建立。
- guest 图形属性：`ro.hardware.egl=angle`、`ro.hardware.vulkan=pastel`、`ro.hardware.gralloc=minigbm`、`ro.opengles.version=196609`，ABI `arm64-v8a`；ANGLE 2.1.24501 的运行渲染器为 Vulkan 1.3.0 SwiftShader Device。无 `ro.kernel.qemu`/`ro.boot.qemu` 标记；HWUI renderer/use_vulkan 为空。
- 本机验收记录的 CVD launcher 模式为 `--gpu_mode=guest_swiftshader`，QEMU `virtio-gpu`，composer `composer3-service.ranchu`，gralloc `minigbm`。内部8已在同一 `127.0.0.1:6520` CVD 基线成功 RootReady，故当前 GPU 模式不是 internal.8 与 internal.9 的已知差异。实际 `cuttlefish_config.json` 未在目标实例常规目录或有界 home 文件名搜索中找到。宿主有 `libvirglrenderer.so.1`，但 `/dev/dri`、`virgl_test_server`、`virgl_test_server_android` 与 PATH 中 `cvd` 均缺失，不能据此确认本机可运行 `drm_virgl`。
- 若后续确认该 CVD 的官方配置入口及 host virgl 支持，可只对本 CVD 将 `gpu_mode` 从 `guest_swiftshader` 改为 `drm_virgl` 做单变量诊断，并保持 APK、data、SDK、Root 不变；本次未执行该图形变更。checkpoint 与 30/60/120 秒截图路径见私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json`。
- 根据外部源码审阅建议，只读检查 app 自有 `/data/user/0/io.github.rakanrkk.dsh_su/code_cache/flutter.impeller.vkcache` 元数据：文件存在，大小 144 B，mtime `2026-11-04 13:18:08.460000000 +0800`；检查时间见私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-impeller-cache-before-diag.json`。未读取内容、清理或改动任何 app data/profile。`arm-renderer67-advice.md` 在所给路径本轮仍不存在，故未独立核验该文件正文。
## APatch67 ARM64 Impeller-opt-out 诊断包对照

- 诊断 APK SHA256 `063fa2debac5582b259142ee4f86fcfd20cc3854e8de93ada557b2a50b10efea`，196806936 B，`1.0.9-internal.9` / VC 11041140 / arm64-v8a，证书摘要与 internal.9 相同。`adb install -r` 返回 Success，DSH UID 保持 10113。
- 安装前应用已自发恢复到 `New chat · This phone` 主界面；Impeller cache 文件当时存在，144 B、mtime `2026-11-04 13:18:08.460000000 +0800`。同版本安装后、UI 启动前该文件已不存在；普通启动后 120 秒复查仍不存在。只查文件元数据，没有读缓存内容或清理 app data/profile。
- 诊断包普通 `am start -n LauncherMist` 返回 1254 ms。启动后 30/60/120 秒均停在 DSH splash；PID 23102、UID 10113、exe `/system/bin/app_process64`，主窗口请求 720×1280、`mHaveFrame=true`，Surface `[0,0][0,0]`。PID 日志显示 Impeller Vulkan 未启用、Flutter 记录 manifest opt-out；ANGLE/OpenGLRenderer 与 SwiftShader 日志仍出现，未见 Dart/Flutter error、ANR 或 Root bootstrap 标记。DshService、RootService、runc、Node 与 3080 未启动。
- 该诊断结果不能单独归因于 Impeller，因为同版本 `install-r` 同时使之前存在的 Impeller cache 文件消失。诊断后仍无 Main/RootReady，因此没有产品 Terminal、网络、MCP 或 Stop 验收。详细时间点、renderer 信号、截图与 cache 元数据保存在私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json` 及其引用的 phase JSON 文件中。
### Screenshot reclassification after SurfaceFlinger inspection

- 2026-11-04 screenshot showing `New chat · This phone` was initially recorded as spontaneous Main recovery. Follow-up WindowManager and SurfaceFlinger inspection corrected that interpretation: `SnapshotStartingWindow for taskId=29` remained present, LauncherMist's app window and Flutter `SurfaceView` were 0×0, active buffer was `0x0/Unknown`, and queued frames were 0. The screenshot was an Android task snapshot, not a live Flutter frame. The earlier pre-diagnostic install screenshot had the same app-window surface `[0,0][0,0]` and is reclassified the same way.
- DshService was foreground, Node PID 23312 was UID 0 in `/dsh-49813dcd-d8a`, and 3080 was listening at that time; this runtime was already present around install and does not prove a fresh diagnostic APK RootReady transition. Current live-first-frame status remains unconfirmed; see private `/home/rakan/dev/avd/tasks/release-matrix64/phase67-live-6520.json`.
### Diagnostic-build warm observation after screenshot reclassification

- 2026-11-04 15:24:41–15:34:41 +08:00，诊断包当前进程未重启，按 60 秒间隔采样 11 次。PID 23102、UID 10113、exe `/system/bin/app_process64`、cgroup `/uid_10113/pid_23102` 保持一致。所有点的 LauncherMist 窗口均请求 720×1280，但 Window Surface 与 SurfaceView 尺寸均为 0×0、active buffer 为 0/Unknown、queued frames 为 0；没有实时 Flutter 首帧。LauncherMist 保持 topResumed，截图出现的 Main 样式仍由任务快照解释。
- 最后一个 PID-only 日志样本未见 Flutter error 或 ANR；DshService foreground、Node PID 23312 UID 0（`/opt/node/bin/node`，cgroup `dsh-49813dcd-d8a`）与 3080 listener 仍存在，但该 runtime 在诊断观察前已存在，不能当作当前 UI 的新启动证据。未进入产品 Terminal/MCP 调用，也未执行 Stop。
- 11 个采样点、截图与 SurfaceFlinger 元数据见私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase67-diag-warm-observation.json`。未再重启 app、修改 GPU/Root 或清理缓存。
## APatch68 ARM64 标准包切片

- 2026-11-04 在 `127.0.0.1:6520` 按设置页 Stop 停止 67 Impeller 诊断运行，再以 `adb install -r` 安装标准候选 `1.1.0` / VC `11041528`。本地 APK SHA256 `8ca2c5e2aae6b26d4e9904160ca4f46b3ac7abda3672002661f74c55ffefce28`，大小 `196808288` B；PackageManager UID 仍为 `10113`，`firstInstallTime` 未变，Legacy SU compatibility 保持 OFF。安装前 APK 的 SHA 与大小在本机独立复核；证书、ABI 与包内标记采用 builder 独立核验结果。
- 普通启动约 15、60、120 秒时仍为 `LauncherMist`，UI hierarchy 没有主界面语义节点；单次 HOME→resume 后约 140 秒的截图仍与 60 秒 splash 截图相同，SHA256 `24bc5f02af8df97477eb51c4fe358ae0f7d4d4e9030eff862b450420cc995014`。当前 PID `25558`、UID `10113`、cgroup `/uid_10113/pid_25558`；本轮 adbd 无法读取 `/proc/PID/exe` 链接。
- 当前样本没有 runc、Node 或 `127.0.0.1:3080` listener，`sys.boot_completed=1`。没有到达 RootReady，因而没有执行产品 Terminal、MCP apps/screen 或本轮 Stop 验收。调度记录在私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase68-live-6520.json`；截图为 `phase68-launch-60s.png` 和 `phase68-resume.png`。
- 曾使用 `runtime-nonmodel65/create-session.mjs` 处理当前设置页启动记录，产品返回 HTTP 401；helper 未重试，URL/token 未输出。临时 `127.0.0.1:38566 → device tcp:3080` forward 已移除，临时 hierarchy 文件已删除。- PID 25558 过滤日志 113 行中保留 84 行启动/渲染/异常类信息，模式 0600；DshLaunch 1 条、Impeller 1 条、SwiftShader 57 条，无 FlutterError、DartException、Exception、FATAL、ANR、RootStarter 或 RootProcess。证据文件 `/home/rakan/dev/avd/tasks/release-matrix64/phase68-pid25558-filtered.log`。
### APatch68 root-level endpoint recheck

- 2026-11-04 用专属 ADB socket 对 `127.0.0.1:6520` 执行无参数 `su` 并通过 stdin 运行只读探针，首行 `id -u` 为 `0`。root 可读 `/proc/net/tcp` 中没有 `127.0.0.1:3080` LISTEN；`/sys/fs/cgroup/dsh-*` 当前无条目，先前提到的 Node PID `23312` 已不存在。当前 DSH app PID `25558` 的 UID 为 `10113`、exe `/system/bin/app_process64`、cgroup `/uid_10113/pid_25558`。没有现存 DSH Node/runc 进程，因此无其 hostrootfs dev/inode 可读。
- 上一轮 HTTP 401 对应 67 运行期间 Settings 页记录的 authority `127.0.0.1:3080`；响应时未同步采样 socket owner。正常 Stop 与安装 68 后，当前 root probe 未见该 listener，且 68 尚未启动 Root runtime、没有新的 launch URL。没有重放旧 token；401 不作为 68 runtime 能力结论。阶段 checkpoint `/home/rakan/dev/avd/tasks/release-matrix64/phase68-live-6520.json`。
## APatch68 ARM64 private startup trace

- 2026-11-04 在 `127.0.0.1:6520` 使用 `adb install -r` 安装私有 trace APK `1.1.0` / VC `11041528`，SHA256 `4e433ec4e6aed4de60ef3ac54e9b08137648d59b209a76d7efe92878318e820b`，196809529 B。UID 保持 `10113`，firstInstallTime `2026-11-04 09:26:35` 未变，Legacy SU compatibility 保持 OFF。trace Dart target SHA256 `88ec08fe96f694960827ba933ed10665992df8b85e85fac63c679d8321b419ee`；trace 日志只按 App UID `10113` 主进程 PID `27425` 过滤固定前缀。
- 以 isolate-main-entry 的设备日志时间重建 30/60/120 秒事件窗口：平台方法 send/complete 分别为 52/52、59/59、74/74；三个窗口的未完成方法数和平台错误数均为 0。`original-main-return` 有记录；首 Dart frame `530 ms`，首 raster timing `16035 ms`，build `0.237 ms`、raster `15491.249 ms`。
- 由于采集启动晚于预定点，截图实际在启动后 `95.632 s` 与 `266.634 s` 获取；两张截图均显示品牌 splash。没有执行 uiautomator 或 instrumentation。当前证据证明 trace 已经过 Dart frame 与 raster 阶段，平台调用无未完成项，但主界面/启动 splash handoff 仍未完成；仅凭这些数据不能归因于某个挂起的 platform Future。
- 该诊断启动期间观察到 Root Node PID `27624`、UID `0`、exe `/opt/node/bin/node`、cgroup `/dsh-941fda56-66b`、rootfs dev:ino `65079:13897`。启动后约 95 秒未见 `3080` listener；约 266 秒时 `/proc/net/tcp` 出现 loopback `127.0.0.1:3080` inode `473102`，并确认 inode 属于 PID `27624`。这是诊断包的 Root runtime 观察，不作为正式 RootReady 验收。详细阶段、采样窗口与私有截图见 `/home/rakan/dev/avd/tasks/release-matrix64/phase68-trace-live-6520.json`。
## APatch68 ARM64 RootGate provider trace2

- 2026-11-04 按 Settings → engine → Stop → confirm 正常停止 trace1。停止前 Root UID 0 只读快照记录 Node PID `27624`、UID 0、`/opt/node/bin/node`、cgroup `/dsh-941fda56-66b`、rootfs dev:ino `65079:13897`、loopback 3080 inode `473102`；该 cgroup 无 runc。停止后设置页显示 Stopped、Root cgroup 与 3080 listener 消失，`sys.boot_completed=1`。
- `1.1.0` / VC `11041528` trace2 APK `2544d9ce0022a64bd66042a96e0e5e1df1cd88b4387c54cf15d5dfe5f7409a9e`（196805434 B）以 `install -r` 升级成功；UID `10113`、firstInstallTime 与原数据保留。trace target SHA256 `9e0e308593a043220ba2cc0f4181c65f2c6c1a34ca21b85f302b4ff89b8cee1c`。Legacy SU compatibility 保持 OFF。
- App PID `28010`、UID `10113`、exe `/system/bin/app_process64`、cgroup `/uid_10113/pid_28010`。首个 RootGate provider 快照在 `952 ms`：`settingsLoaded=false`、`runtimeLoaded=false`、`runtimePhase=notInstalled`、`prefsLoaded=true`、`activeHostKind=local`、`localClient=not-created`。第二个样本 `5957 ms` 起前三项已变为 `true/true/starting`，prefs 仍 true、host kind local。后续 60 个固定 trace 样本的状态转移为：`25960 ms` localClient 变为 `loading=false,hasError=false,connected=false`；`225957 ms` runtime phase 变为 `running` 且 localClient 开始 loading；`240956 ms` localClient 为 `loading=false,hasError=false,connected=true`。没有 provider-container-missing、root-gate-sample-error 或 platform-error。
- 首次计划 30 秒采样时实际已到约 `109.7 s`，截图仍为品牌 splash；固定 trace 已从进程内时间戳补足 30/60/120 秒窗口。60 个 provider 样本至 `295957 ms`；之后约 5 分钟截图显示 live `NoDeepSeekkeyNoDeepSeekkey` chat 与 `No DeepSeek API key yet` 提示，产品主界面可见，当前屏幕截图 `/home/rakan/dev/avd/tasks/startup-trace68/trace2-latest.png`。这说明加载门槛并非永久停留 false：RootGate providers 很早已 loaded，runtime 约 226 秒变为 running，local connection 约 241 秒连接完成；品牌 splash 持续时间约数分钟。
- trace2 运行中 Node PID `28200`、UID 0、`/opt/node/bin/node`、cgroup `/dsh-a9290f45-b64`、rootfs dev:ino `65079:13897`；loopback `127.0.0.1:3080` inode `485457`。这是诊断运行态，未作为标准68 RootReady/MCP/Terminal验收。未执行 uiautomator、instrumentation 或模型 API 请求。
- 采样 timeline、root probes、截图与 package metadata 入口在私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase68-trace2-live-6520.json`。- 收到后续指令后，trace2 在主界面正常进入 Settings → This phone's engine → Stop → confirm。确认后约35秒截图显示 `Stopped`；root UID 0 只读复查无 DSH cgroup、Node `28200` 已从其 owner cgroup 消失、`127.0.0.1:3080` 无 listener，`sys.boot_completed=1`。App PID `28010` 仍在设置界面；trace2 仍安装，VM 保持运行。停止截图 `/home/rakan/dev/avd/tasks/startup-trace68/trace2-stop-plus15.png`，checkpoint `/home/rakan/dev/avd/tasks/release-matrix64/phase68-trace2-live-6520.json`。
## APatch69 ARM64 standard package cold-launch result

- 2026-11-04 在 `127.0.0.1:6520` 对标准候选 `1.1.0` / VC `11041954` 执行 `adb install -r`，APK SHA256 `b40d48a73a35c89df02db4971bfa7733bf6c7609e5463cbf9afecafa7a8fb3a0`，196813892 B；PackageManager UID 保持 `10113`，firstInstallTime 保持 `2026-11-04 09:26:35`，既有 Manager UID grant 与 Legacy SU compatibility OFF 未改。此包为标准 `lib/main.dart`，ARM 默认 Impeller，无 overlay。
- 普通启动后记录截图与 Root UID 0 自有 cgroup/socket 探针，实际采样时间为约 48、142、238、333、420 秒。每个采样均显示 DSH 品牌 launch splash；前台为 `io.github.ccch1mneyyy.dsh_app.LauncherMist`，App PID `28741`、UID `10113`、cgroup `/uid_10113/pid_28741`。Adbd 无法读取该 PID 的 exe 链接；同一 UID app process 与自身 cgroup 可确认。
- 约 420 秒时，root UID 0 探针仍无 `/sys/fs/cgroup/dsh-*`、runc/Node 或 `127.0.0.1:3080` listener；`sys.boot_completed=1`。own-PID 日志中仅有一条 `DshLaunch` splash handoff；没有 FlutterError、Dart exception、FATAL、ANR、RootStarter 或 RootProcess 标记。未到达 live Main、RootReady、产品 Terminal 或 MCP，因此未做网络/MCP/Stop验收。
- 该标准包冷启动在超过 7 分钟后仍停在 splash，Root bootstrap 未开始。当前失败阶段是标准 Flutter app 前台启动/主界面 handoff；日志不足以把它归因于 Root grant 或某个平台调用。未清数据、重装、换 GPU、改 SDK 或授权。阶段数据和五张截图见私有 `/home/rakan/dev/avd/tasks/release-matrix64/phase69-live-6520.json`；安全过滤的 PID 日志 `/home/rakan/dev/avd/tasks/release-matrix64/phase69-pid28741-filtered.log` 为 mode 0600。
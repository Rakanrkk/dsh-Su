# Suki 正常 Main 验收（5586）

脚本入口：`tooling/lab/sukisu-main-smoke.sh`（子命令：默认安装链、`--postboot`、`--host`、`--auditpm`、`--bootwait`、`--gpuinfo`、`--extractwait`、`--diag`、`--applog`、`--flutterlog`、`--logtail`、`--ui`、`--rawui`、`--shot`、`--tap/--swipe/--density`、`--main/--direct-main`、`--wait`）。host 侧 root 脚本在 `/home/rakan/dev/avd/suki-*.sh`。日志输出统一脱敏。5037 全程 pid 51730 未重启；真机未触碰。

## 结论（13:37 owner收尾）

- 5586 本轮从**另一 owner 12:14 重定向污染盘**恢复：坏 `userdata-qemu.img.qcow2`（qemu-img 判 raw，块 0 文本）与 cache stub 已按时间戳备份，官方 API36 包实际用 `data/empty_data_disk` 让宿主初始化空盘；重建后 unit 可冷启。12:14 后受污染的旧 GPU 结论不能当纯 GPU 对照。
- 37.2.13 与 37.2.12 在**同一干净盘**上均出现宿主 `libgfxstream_backend.so` SIGILL（13:15:56、13:27:29、13:33:46），Magisk 侧已取共同真栈；不能归因单一 binary、`-gpu lavapipe` 或 SwiftShader。lavapipe 只明确控制 Vulkan，GLES 实测仍 swangle/ANGLE Mesa llvmpipe。
- SukiSU v4.3.0 (41100) 已装，DSH e7b (VC11031041) 设备端 hash 一致，真实 UID=10151；Superuser 放行 UI 截图与 `1 of 3 apps granted` 均确认。但 Root 流程未进入 Dart，**未取得 RootReady**。
- 正常 Main 首个错误仍是 Flutter `ResourceExtractor` 解包截断：37.2.13 与 37.2.12 两次真实新提取都产出 kernel 16MiB / isolate 5.3–7.7MiB / vm 0，触发 `Can't load Kernel binary: Invalid kernel binary`。清除 marker+三 blob 后重试仍同型失败；未改提取器、未用临时复制替代、未重装 e7b。
- 13:10:52 一次外部优雅关闭 raw journal 中只有优雅退出与 unit Deactivated，无 `Stopping` 行；不能据此推断别的 owner。13:36:59 主动 stop 后 13:37:16 超时 ABRT 停止，属我方收尾。
- 现场：unit `inactive`，坏盘/配置备份在 `/home/rakan/dev/avd/backups/backup-dsh-su-sukisu-owner-*`；DSH 数据、SukiSU 授权、截断资产保留，等 VC11031050 / 11031051 全新输入。

## 修复与验收轮时间线（13:03–13:37）

- 13:03 unit inactive；备份坏 userdata qcow2(6.4GiB raw)+cache stub+unit/config → `backup-dsh-su-sukisu-owner-20261103T050303Z`。
- 13:05 删除污染盘，写 37.2.13+lavapipe override（备份 `…config-20261103T050547Z`），冷启 PID1147558 初始化空盘；实测 `vulkan_mode_selected:lavapipe gles_mode_selected:swangle`。
- 13:09 SukiSU+e7b 安装 Success，DSH 设备端 SHA=e7b77e66…fc5、UID10151。
- 13:10:52 非我方优雅关闭，13:10:57 Deactivated；重启 PID1153095。
- 13:15:56 37.2.13 干净盘首次 SIGILL，NRestarts=1。
- 13:16–13:20 重启后 SukiSU UI DSH SU→UID10151→Superuser 开→返回 1/3 granted+ROOT 标签。
- 13:22:14 e7b 首次正常 Main first error（Dart kernel invalid；资产 16MiB/7.7MiB/0）。
- 13:25:25 切 37.2.12 脚本被权限拒，override 未变；13:27:29 仍 37.2.13 SIGILL。
- 13:28:19 写 37.2.12 override 缺 SDK_ROOT 连续失败；13:29:09 补 SDK_ROOT 后 37.2.12 PID1167398 启动成功。
- 13:31:02 37.2.12 首次 Main 复用 13:27 截断资产同错误（未做新提取）。
- 13:33:46 37.2.12 SIGILL，NRestarts=1；13:34:02 重启成功。
- 13:36:03 真实新提取尝试：Found extracted resources→仍截断（16MiB/5.3MiB/0），13:36:03.482 同错误；PID2495。
- 13:36:59 主动 stop 保全现场；13:37:16 优雅超时 ABRT 停止，reset-failed 后 inactive。

## 证据与备份清单

- 截图：`/home/rakan/dev/avd/lab-shots/suki-shot-052137.png`（Rootgrant勾选）、`suki-shot-052241.png`（Main超时黑屏）；Windows 复本 `_sukisu_rootgrant.png`、`_dsh_main_error.png`。
- 备份：`backup-dsh-su-sukisu-owner-20261103T050303Z`（坏盘）、`…config-20261103T050547Z`（37.2.13+lavapipe）、`…binary-20261103T052909Z`（切37.2.12前）。
- 日志入口：`journalctl -u dsh-su-sukisu.service --since 13:03`（全部宿主事件）；13:22/13:31/13:36 App logcat 已在会话记录。
- 15:31–15:40 同一 5586 生命周期闭环（脚本 `dev/avd/tasks/sukisu-life-cli/sukisu-life.sh --start/--verify`，设备侧 `su 0 sh /data/local/tmp/sukisu-life-device-check.sh`）：旧 `dsh-1320cbf4-8cb` PID4530 gone、`/sys/fs/cgroup/dsh-1320cbf4-8cb` gone、guest 3080 absent，App 仅剩 PID23841。UI 一次点击 `Start engine` 后新容器 `dsh-62181362-600` PID25854 UID0 cgroup `/dsh-62181362-600`，`127.0.0.1:3080` LISTEN，日志新增 `DSH is listening`。`runc list -f json` 官方空列表返回 `null`，脚本按 `null`/`[]`/历史 stopped 视为合法，仅非零或无效 JSON 报错。autoStart 关闭时普通 Main 处于 Stopped 属预期，不当作 Root 错误。
- 15:45–15:50 Engine 页原 UI Stop→确认弹窗→旧 `dsh-62181362-600` PID25854 退出、cgroup gone、3080 absent、UI Stopped；Start→新 `dsh-aca03233-2a9` PID29872 UID0、cgroup 同名、3080 LISTEN、日志 `DSH is listening`（prepare 14 ms，dsh 4643 ms）。截图在 `dev/avd/tasks/sukisu-life-cli/evidence/engine-*.png`。
- 16:13–16:22 冷启动首 session 死锁实证：new-chat palette 只有 4 个 app 命令（`commands_state.dart:263-267` 仅用 `_lastHostCommands` 缓存），无 host command；经授权发送固定文本 "Local terminal verification session."，本地错误 "No DeepSeek API key yet"（0.4 sec，无外呼成功），session 创建。Session detail → Terminal PTY `root@localhost:~/workspace`：`id -u`=0、`node -p process.getuid()`=0、`python3 os.getuid()`=0；`/tmp/suki-life-probe-1103.txt` 写读删全部成功（ls 确认 gone）；`getent hosts api.deepseek.com` 解析 175.43.195.140。PTY 注入层剥引号：含 `()` 的命令需 `\(\)` 转义。截图 `evidence/{slash-palette,after-send,terminal-id,node-uid-final,probe-file,dns}.png`。
- 16:26 收口：16:23:41 只读快照 `dsh-aca03233-2a9` running PID29872 UID0、cgroup 同名、3080 LISTEN、App 23841；日志 15:47 `runc exited with code 137` 为 UI Stop 优雅路径，非故障。Node 最终实际可执行文本 `node -p process.getuid\(\)`（bash 转义括号，等价引号包裹；未转义时 PTY 注入层剥引号导致 bash syntax error，属测试输入问题非产品 fail）。设备端 `/data/local/tmp/sukisu-life-device-check.sh` 与 `/sdcard/suki-life-*.png` 已清理，脚本本体保留在 `dev/avd/tasks/sukisu-life-cli/`；VM 与引擎保持运行供后续升级 smoke。

## debug60 SharedStorage Off 后现场

- SharedstorageOn 后原 PTY 读取 /sdcard/Download/suki-life-mount-1103.txt 成功；随后 Off 触发 UI 自动 restart，容器重建为 dsh-bcb62d69-d79。
- 当前核实：App UID10153，flutter.phone_storage=false；bundle config.json mounts 仅含 /dev、/proc、/dev/pts、/dev/shm、/sys，OCI 不含 /sdcard 或 /storage。
- 现场 root 进程 io.github.rakanrkk.dsh_su:root:0 PID29184 UID0；runc PID29198；Node MainThread PID29219 UID0，cgroup 0::/dsh-bcb62d69-d79，127.0.0.1:3080 LISTEN。
- 本段只落盘已有 On/Off 结果与当前 Off 状态，未再次 toggle，也未改 AgentReadOnlyFullAccess。

## debug61 升级（18:3x）

- APK SHA256=0807400270f163a075ebab01be201b530b1b30bb253e36b3ac81402f406df26c；签名 SHA256=abecaedc407b21b56da2cee26a6802a506da1bc9ad296c0e461d2da279b72026；versionCode=11031061。
- install -r --no-streaming Success；UID 保持 10153。
- 安装后旧 App 进程被替换、旧容器进程短暂成为孤儿；按升级收口用 root 定向结束 29219/29198，dsh-bcb62d69-d79 cgroup 与 127.0.0.1:3080 随之消失。
- force-stop 后目标 App、root/runc/dsh-* cgroup 与 3080 均为空，作为 fresh Main 起点。

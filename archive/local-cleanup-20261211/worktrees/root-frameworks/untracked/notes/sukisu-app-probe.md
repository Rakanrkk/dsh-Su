# SukiSU App UID 真实探针（5586，dsh-su-sukisu-api36）

- APK: app-x64-debug.apk, SHA256 71e4516f...c688177, 包 io.github.rakanrkk.dsh_su, debug cert SHA abecaedc...b72026, versionCode 1103032520。
- 入口: am start -n io.github.rakanrkk.dsh_su/io.github.ccch1mneyyy.dsh_app.diagnostics.RootShellProbeActivity（不 monkey / 不默认 launcher，避免触发 MainActivity 旧 PRoot 流程）。
- 官方 manager 授权：SukiSU UI Superuser 列表进入 DSH SU App Profile，打开 Superuser 开关后 /data/adb/ksu/.allowlist 写入该包；ksud CLI set-manager 因 CONFIG_KSU_DEBUG 未启用不可用，temporary-root status 10151 显示 permanent。

## 结果

- 授权前: RESULT=START_ERROR IOException Cannot run program /system/bin/su: ENOENT（App mount namespace 内无该虚拟入口）。
- 授权后: PROBE_START=true, APP_PACKAGE=io.github.rakanrkk.dsh_su, APP_UID=10151, SELINUX_CURRENT=u:r:untrusted_app_27:s0:c151,c256,c512,c768, SU=/system/bin/su MODE=COMMAND, UID=0, STDERR=EMPTY, EXIT=0, RESULT=OK。重复 force-stop + 重启动 + 点按钮两次均 RESULT=OK。
- /sys/fs/selinux/enforce 读取在 App 域被 SELinux 拒绝（avc denied read enforce），属预期，不影响 su 链。

## 已知坑

- sucompat 的 /system/bin/su 虚拟入口只对已授权/管理器信任的进程挂载可见，App mount namespace（mnt 4026533048）授权前看不到；授权后 ProcessBuilder 直呼 /system/bin/su -c id 即 UID0。
- mount_hide feature 曾临时关闭再恢复，与 App 授权开关无冲突；mount_hide 当前恢复 enabled(1)。
- 探针只证明真实 App UID + /system/bin/su -c 命令模式可用，不代表 DSH 完整 runtime 通过。

## /data 空间快照（2026-11-03 05:4x）

- 实测 /data 分区（dm-53，ext4）总 5.8G，已用 964M，可用 4.8G（17% 使用率）。 当前 726M。
- 512MB 写入测试通过（dd 到 /data/local/tmp 456MB/s），删除后恢复原值。
- AVD 配置 disk.dataPartition.size=6442450944（6GB），userdata-qemu.img.qcow2 当前 2.2GB（含之前安装/测试占用量），硬件不构成 x64 rootfs ~750MB + 升级暂存一份的瓶颈。
- 结论：不需要扩容或调整 userdata，够 runtime 安装+升级。只有真实空间不足时才处理。

## rootfs 就位与双上下文 Node（2026-11-03 05:5x）

- APK 内 assets/runtime/rootfs-x86_64.tar.xz（sha256 c70e6dfe...181a4，164999784B）推入 App 私有目录 /data/data/io.github.rakanrkk.dsh_su/files/runtime/，busybox tar xJ 解出 19 顶层目录，/data 用量 1.9G/5.8G。
- 解压后 SELinux 上下文默认 app_data_file:s0 无 MLS 类别，App 域（untrusted_app_27:c151...）读普通文件 Permission denied；chcon -R + find -type l chcon -h 全树改为 app_data_file:s0:c151,c256,c512,c768 后恢复。
- Node v24.22.1 实测两上下文：run-as（App UID 10151）输出 {uid:10151,gid:10151,ver:v24.22.1}；SukiSU su root 输出 {uid:0,gid:0}。执行方式固定 rootfs 自带 ld-linux + LD_LIBRARY_PATH=rootfs lib（不依赖 Android linker）。
- tar 需 busybox 版本（toybox tar 不带 xz 解码）；xz 走 busybox xz。后续 RuntimeInstaller 应在解压后自动 chcon -R -h，已被验证为必要步骤。

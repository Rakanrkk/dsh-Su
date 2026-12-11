# Root 写入文件与 App 文件操作审计

审计范围：只读源码审计。未在模拟器执行权限/导出/reset 用例；以下是代码路径和 Android/Linux 权限语义推论，运行行为仍待候选 APK 验收。

## 结论

- 首次安装没有 root 产物：`RuntimeInstaller.install` 在 App UID 下解压到 `files/runtime/staging`，然后激活 rootfs。TarExtractor 保留压缩包目录/文件 mode，但写入者仍是 App UID。因此首装不因既有 root-owned 文件失败。
- root-owned 且 App UID 不可写的**非空目录**会令普通 reset 的 App UID 递归删除失败；这不是所有 root 使用都会遇到的必现故障。普通 `mkdir` 在常见可遍历 mode 下仍可让 App UID 遍历，但不能从 root-owned 父目录删除子项。确定复现条件：guest root 执行 `umask 077; mkdir -p /root/workspace/.private; printf x > /root/workspace/.private/item`，随后 App UID 递归访问会被 `.private` 的 0700 权限挡住。主动 `chmod 700` 或 `umask 077` 是用户正常的私有文件需求，产品不能为了 App 清理而自动放宽源目录权限。
- 升级不是每次都会被 root 所有权挡住。它先由 App UID 将 `/root` 整目录改名到 `home.carry`（不需遍历其子项），再清理旧 rootfs。若旧 rootfs 的其他位置（例如用户安装软件创建的 root-owned 非空目录）App UID 无法递归删除，strict mount guard 会报错，升级停在激活阶段。只在 `/root` 下的私有文件由 `home.carry` 搬运，通常不阻塞这一步；若 root 用户还改了 rootfs 父目录权限，搬移 `/root` 也可能失败。
- 本地 rootfs 产物的打开/分享/下载是条件风险：Dart/Natively 的 resolver 在 App UID 直接读取 host 文件。用户明确把某文件设为 0600，AppUID直接读取就会失败，这是符合预期的私有权限；但用户点击“打开/分享/保存”时，应通过 root 读取所选文件到 App 可读的临时副本，再继续现有 FileProvider/MediaStore 流程。不能因此改源文件/目录权限。`/sdcard/Download/DSH-Go` 的 `listOutputs` 属于共享存储路径，不受 rootfs 访问检查链影响。

## 调用链与证据

### 首装与升级

- `RuntimeController.kt:184-216` 安装流程在 worker 调 `installer.install`。
- `RuntimeInstaller.kt:37-42,54-105` rootfs 位于 `context.filesDir/runtime/rootfs`；安装先恢复旧 reset，再 App UID 清 staging、校验与解包，调用 `activateRootfs`。
- `TarExtractor.kt:47,68,110-131,166-172` 延迟恢复 tar 目录 mode，文件也恢复 tar mode；没有设置 tar uid/gid 的路径，宿主文件由解包的 App UID 创建。mode=0 目录/文件默认 0755/0644。
- `RuntimeInstaller.kt:167-186` 升级把旧 `/root` 改名为同级 `home.carry`，清理 retired/rootfs，激活 staging 后再移回 home；删除旧树仍调用 App UID 的 `deleteRecursivelySafely`。

### Reset 与删除

- `RuntimeController.kt:451-493` reset 先 `p.stop()`、等待 `p.awaitExit(15_000)`，暂停日志盘写，再调用 `installer.reset`。
- Root 分支 `DshProcess.kt:385-396` 关闭 stdin 并调用 RootService 代理的 `session.kill()`。
- `DshRuncClient.kt:421-438` RootService `probe.stop(containerId, stateRoot)`；`RootProbeService.kt:77-95` 对本容器 `runc kill` 并等待 runc 进程退出，再执行 `runc delete --force`。这先结束容器进程并移除该 OCI container/cgroup，再进入 rootfs 文件重置；当前代码没有另一条通用 rootfs unmount API。
- `RuntimeInstaller.kt:128-129,391-430` reset 由 App UID 执行 `retireRuntime`：在 App files 同级 rename 整个 runtime，然后将指定保留项从旧 rootfs `renameTo(runtime-keep)`，最后递归删除 retired 树。
- `RuntimeInstaller.kt:316-343` 先用 MountGuard 检查 self/host mountinfo；strict root build 在无法证明无挂载时拒绝删除。之后 `deleteRecursivelyLenient` 直接由调用 UID `listFiles/delete`，尝试 `Os.chmod(path,0700)` 也仍是 App UID；非空 root-owned 目录无法遍历/删内容，最终 strict guard 检查残留并抛错。
- `DshRuncClient.kt` root 容器配置为 MNT-only、rootfs 子挂载 `rprivate`（当前候选分支里 PhoneBridge/DshRuncClient 正由另一个 owner 修改）。进程退出后私有 mount namespace 随进程消亡；先完成 runc stop/delete、再校验 host/self mountinfo、再移动或删除 rootfs，是顺序约束。若 MountGuard 看见 rootfs 下仍有 mount，操作应失败并报告具体挂载，不能递归跨越或随意 umount；只可清理由本 container 拥有且已核对的 mount/cgroup。

### 打开、分享、下载

- `artifact_files.dart:124-132` 本地 engine artifact 先调用 `FilesChannel.resolveGuest(artifact.path)`。
- `FilesPlugin.kt:84-89` `resolveGuest` 调 `GuestFiles.resolve`；`GuestFiles.kt:25-57` 将 guest path 映射为 `filesDir/runtime/rootfs/...` 的宿主 `File` 并要求 `isFile && canRead()`。
- `artifact_files.dart:178-205` resolver 返回的同一文件再交给 open/share/save-to-Downloads。
- `FilesPlugin.kt:104-151` `open` 由 App 进程 `FileProvider.getUriForFile`，必要时 App 进程 `file.copyTo(cache)`；FileProvider 不会提升读取 UID。`FilesPlugin.kt:201-240` Downloads 写入也先在 App 进程读源文件再写 MediaStore。
- `FilesPlugin.kt:260-278` `listOutputs` 只遍历 PhoneStorage hostRoot 下两个 Downloads 目录，不扫描 rootfs。

## 现有 root 能力与最小修复

- `IRootProbe.aidl:6-18` 只有 identity/start/stop/waitExit；`RootProbeService.kt:38-110` 的 root binder 只运行 runc lifecycle，没有文件复制/rename/delete API。`RootCommands` 只枚举 su 入口并拼 app_process 命令（`PrivilegedCommands.kt:15-29`）；不是文件后端。
- `DshRuncClient.Session.selectRootShell`（`DshRuncClient.kt:145-166`）内部能用 libsu 选 root shell，但 selection/helper 为 Session 私有；root 模式实际交给 RootService。当前没有可供 Installer/FilesPlugin 调用的共享 root filesystem API。
- 候选62不必改 PhoneBridge.kt 或 DshRuncClient.kt。最小隔离改动是新增一个独立 RootFilesService/AIDL client，只提供两项窄操作：其一，在 runtime 已 stop 后执行 rootfs mountinfo 验证、按 ResetKeep 名单搬运保留项并清 retired；其二，按 rootfs 内绝对 guest path 打开指定 regular file，流式复制到 App 预先创建的 cache 文件 FD。复制只在用户明确触发打开/分享/下载时发生，不改源权限。路径必须规范化限制在 canonical rootfs 内、拒绝越界 symlink；MountGuard 前置与事后检查保留。
- 顺序固定为：DshProcess.stop → runc kill/等容器退出/runc delete（owned cgroup）→ RootFilesService 检查本容器 mount namespace 已退出及 self/host mountinfo 没有 rootfs 子挂载 → reset 搬运/删除或按用户操作复制文件。未验证的 mount/cgroup 留存必须硬失败；不能跳过 guard，也不能无条件 umount。
- 模拟器验收最小用例：fresh install；普通 reset 空保留；root 运行中通过 `umask 077` 创建私有目录和文件后 reset；同一私有文件经用户选择导出；升级时在 `/usr/local/lib` 创建 root-owned 非空子树。记录是否成功以及 stop 后 owned cgroup、容器 PID、mountinfo 残留。当前所有用例均未运行。

## Cleanup confirmation caveat

源码的正常顺序是 `RuntimeController.reset` → `DshProcess.stop` → `DshRuncClient.Session.kill` → RootService `probe.stop` → `runc kill` / 等 runc run 退出 / `runc delete --force` → `installer.reset`。但当前等待只确认线程结束，不确认 runc container/cgroup 删除成功：`DshProcess.kt:361-367` 的 `awaitExit` 返回 `ending?.isAlive != true`；`DshProcess.kt:385-405` 仅记录非 `ok` stop 状态；`DshRuncClient.kt:365-389` 把 `waitExit` 返回的任何非 `timeout` 错误（包含 `deleteFailed`）记为 `onRemoteExit(-1)`；RootService `stop/waitExit` 在删除失败时会返回错误文本。随后 `RuntimeController.kt:458-465` 仍只检查 `awaitExit` 布尔值并调用 reset。因此“先调用了 runc delete”有源码证据，“owned cgroup 已成功清空后才 reset”当前没有保证。

若把 root 文件 reset 接入候选62，最小必要安全改动要让 `Session.kill` 与 `waitExit` 的 cleanup 结果成为 `awaitExit` 的成功条件，并在 runc 删除失败时保持 reset 停止；成功结果应代表 runc delete 完成。mount guard 仍在搬移/递归删除之前核验 host/self mountinfo。只在这两个确认都成功后执行 root 侧搬移/删除。这个 gate 要触碰 `DshRuncClient.kt`（或等价 runtime lifecycle 层）；PhoneBridge.kt 不相关。文件导出则可通过新增独立 RootFilesService，不需要改 PhoneBridge.kt 或 DshRuncClient.kt。

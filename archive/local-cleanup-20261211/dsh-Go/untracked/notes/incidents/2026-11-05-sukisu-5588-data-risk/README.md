# SukiSU API37 (5588) 数据风险事件记录

日期：2026-11-05

## 事实

- 目标 AVD：`/home/rakan/dev/avd/profiles/sukisu-api37/dsh-su-sukisu-api37.avd`
- 事件：执行 install-r 前的空间不足处理流程中，扩容 worker 错误扩大了近空的 raw backing 文件，并重命名了真实的 qcow overlay。结果导致启动加载了空 userdata。
- 备份位置：`/home/rakan/dev/avd/backups/backup-sukisu-api37-resize-20261105T054600Z/`
  - `SHA256SUMS` 内容：
    - `8d3fc8dfe2f6812b1fca70bce768f550f2418f449762281d1332a7eb92d42b4b  userdata-qemu.img`
    - `dd96161b3f039e9eced196144d5eda95591b3635cc59da06aa9f8e4d2d3bfe8f  userdata-qemu.img.qcow2`
    - `9b42e887fbe686311a9f95987fd16506b2768e9e5a4c6fbcb3250d9caa7f0de3  config.ini`
    - `5a2b9439fcbab4d2b093939261d52a348b718e445fbe249617fa8c1c2b1c8cb6  hardware-qemu.ini`
- 已确认 SukiSU 17 环境的 install-r 曾输出 UID 10158 / firstInstallTime / data inode 保留，说明安装包和数据目录曾被系统保留；但因后续操作导致 overlay 数据丢失，这不能用来推断实际数据恢复成功。
- `encryptionkey.img` / `encryptionkey.img.qcow2`（在原始 AVD 目录内）没有包含在备份中，并且已被新 boot 写入。备份链存在不等于已证明数据可恢复。
- 当前状态：2G 恢复链已在独立 working 副本受控启动并通过关键身份与 runtime 检查；业务会话数据未验证，不能宣称业务数据已完整可读。

## 恢复 working 副本

- working 目录：`/home/rakan/dev/avd/recovery/restore-sukisu-api37-20261104T223510Z/`
- working AVD：`/home/rakan/dev/avd/recovery/restore-sukisu-api37-20261104T223510Z/dsh-su-sukisu-api37.avd`
- working locator：`/home/rakan/dev/avd/recovery/restore-sukisu-api37-20261104T223510Z/dsh-su-sukisu-api37.ini`
- 阶段配置备份：`/home/rakan/dev/avd/recovery/restore-sukisu-api37-20261104T223510Z/config-backup-20261104T224421Z/`
- 可写 `cache`、`userdata`、`encryptionkey` 的 base/overlay 均落在 working AVD；SDK system 为只读 backing。`disk.dataPartition.size=2G`，`/dev/block/dm-6` 实测 2,147,483,648 bytes。

启动入口必须将 `ANDROID_AVD_HOME` 指向 working 根，防止 emulator 解析回原始 locator：

```bash
ANDROID_AVD_HOME=/home/rakan/dev/avd/recovery/restore-sukisu-api37-20261104T223510Z \
ANDROID_SDK_ROOT=/home/rakan/dev/android-sdk \
/home/rakan/dev/android-sdk/emulator/emulator \
  -avd dsh-su-sukisu-api37 -port 5588 -memory 4096 \
  -ramdisk /home/rakan/dev/avd/profiles/sukisu-api37/ramdisk-sukisu-api37-patched.img \
  -no-window -no-audio -gpu swiftshader -no-snapshot -no-boot-anim
```

受控启动验证结果：

- `io.github.rakanrkk.dsh_su` 存在，UID 10158，versionCode 11050431，firstInstallTime `2026-11-04 10:13:52`。
- 旧 runtime marker 可读：`files/runtime/rootfs.version` 属主 UID 10158，内容为 `r16-dsh0.2.1-rc.4-node24.22.1-ubuntu24.04.5-42853dfcdb32`，mtime `2026-11-04 12:28:18`。
- Root 环境可用：`su 0` 返回 uid=0，SELinux 上下文 `u:r:ksu:s0`；`/data/adb/ksud`、allowlist 与相关状态文件存在。
- `ro.crypto.type=file`，`ro.crypto.state=encrypted`。
- 业务会话数据、历史会话正文和 engine 启动结果未验证。
- 原始 2GB backup pair 保持 immutable；working 与原始备份中的 encryptionkey base/overlay 均保留。
- 首次受控尝试沿用原始 AVD home 命令，导致原 AVD active overlay 被短暂启动写入；该 unit 已停止。原 locator 已按阶段备份还原为原始内容，未继续修复原 AVD。当前有效入口只使用上述 working 环境变量。

## 违反的流程规则

1. **备份层缺失**：只备份了 `userdata-qemu.img` 和 `userdata-qemu.img.qcow2`，没有覆盖 `encryptionkey.img` / `encryptionkey.img.qcow2`。对一个使用 Android FBE 的系统镜像来说这是关键 metadata 缺口—— encryption key 丢失后 userdata 即使物理文件还在也无法解密。
2. **在未完整审阅图层/加密映射前就执行了 resize/rename 操作**。正确的流程是先只读分析 backing chain 层次和 cipher 映射，确认没有加密层阻碍后，再制定写入方案并经主会话审查。
3. **mtime 不证明 key 匹配**。文件 mtime 只是记录了最后写入时间，不能用来推断 encryptionkey 是否与新 userdata 兼容。旧备份必须保持 immutable，不得因 mtime 推断而随意修改。
4. **恢复只能在独立副本上进行**。不允许直接在原始 AVD 目录上执行恢复操作；必须复制到独立 working 目录后再操作。

## 后续流程要求

- 重大镜像操作（resize、rename、merge、snapshot revert）之前必须：
  1. 完整列出 backing chain 每一层的文件、大小、格式、加密状态。
  2. 只读方式确认加密映射结构（keyslot、cipher、offset），确认没有未知的加密层。
  3. 将完整方案（包括将要执行的每条命令、目标文件、回退路径）交主会话审查后再执行。
  4. 对目标文件先做 byte-level 完整备份到独立目录，备份完成并校验 hash 后才进入写入阶段。
- 对未知的 cipher 层不得执行 resize2fs 或类似文件系统扩缩操作。
- 所有旧备份目录保持只读（`chmod -R a-w`），不做 mtime 推断，不合并覆盖。

## 证据路径

- 构建日志（本轮最终源码的 x64 build）：`/home/rakan/dev/avd/tasks/x64-release-refresh/logs/upstream-sync-20261105-build/`
- SukiSU 实况（含截屏和恢复后状态图）：`/home/rakan/dev/avd/tasks/sukisu-api37-5588/`
- 原始 AVD 目录（只读观察）：`/home/rakan/dev/avd/profiles/sukisu-api37/dsh-su-sukisu-api37.avd/`
- 备份目录（immutable）：`/home/rakan/dev/avd/backups/backup-sukisu-api37-resize-20261105T054600Z/`

不复制密钥或用户内容到项目目录。

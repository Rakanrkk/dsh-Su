# device_root_probe emergency local report

手机操作已全部停止。以下仅本地只读汇总，不做任何手机调用、不修改文件。

## 已确认的本地脚本

实际使用并保留在本地：

- su_probe_parent.sh（最终修正探针）
- run_su_probe.sh（push/执行/第一次清理）
- cleanup_su_probe.sh（尝试第二版清理）
- ns_probe_parent.sh / ns_probe_child.sh（旧原版rootfs探针）
- run_namespace_probe.sh
- readonly_host_check.sh / run_readonly_host_check.sh

## 命令时间顺序

1. 旧探针：向 /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/{apex,system} 执行 mount -o bind，chroot失败。后续已umount并清理 /data/local/tmp/dsh-go-*，未用-R。

2. 只读host检查：只 ls/readlink/grep/mount，无挂载。

3. 最终修正探针 su_probe_parent.sh：
- 在 /data/local/tmp/dsh-su-probe.<ts>.<pid>/tinyroot 下执行。
- unshare -m 后 mount -o rprivate /，rc=1，stderr=bad /etc/fstab。
- 继续判断依据：
  `grep -E "(shared|master)" /proc/self/mountinfo | grep -qE "^(/|/dev|/proc|/apex|/system) "`
  若匹配则 exit 11。实际过滤后未见这些字段，因此继续。
- 随后执行：
  mount -o bind /system tinyroot/system
  mount -o rbind /apex tinyroot/apex
  mount -o bind /dev tinyroot/dev
  mount -o bind /proc tinyroot/proc
  全部 rc=0。
- getprop 成功，cmd 打不开 /dev/binder。

4. 第一次清理 run_su_probe.sh：
`su -c 'rm -rf /data/local/tmp/dsh-su-probe.* /data/local/tmp/dsh-su-probe-parent.sh'`

这条命令在 bind mounts 未卸载前直接递归删除 tinyroot，
产生海量 Read-only file system / Operation not permitted 错误。
没有先执行 umount。这是重要事故线索。

5. 手工清理：
- umount .../tinyroot/proc rc=0
- umount .../tinyroot/dev rc=0
- umount .../tinyroot/apex 首次 Device or resource busy
- umount .../tinyroot/system rc=0
- 此时 /proc/self/mountinfo 中仍剩 89 条 dsh-su-probe。
- 后续执行 umount -l .../tinyroot/apex rc=0
- mountinfo 中 dsh-su-probe 条目变为 0。

6. 再次 rm -rf probe 目录，再次出现大量只读/权限错误。
最终目录被删除。
验证：
- /proc/self/mountinfo 中 dsh-su-probe = 0
- /data/local/tmp/dsh-su-probe* = 0

## 已确认问题

- run_su_probe.sh 的 cleanup 使用 rm -rf，但未先卸载挂载点。
- cleanup_su_probe.sh 中写了 umount -R，但实际执行输出显示第一次清理走的是 run_su_probe.sh，
  cleanup_su_probe.sh 未成功完成（大量错误后被中断）。
- 唯一确认成功卸载 apex 的是 `umount -l`。
- 没有执行过 reboot/input/系统改动。
- WSL 本地无仍在运行的探针进程。

## 本地现场

- 所有脚本仍在 /home/rakan/.cache/dsh-go/ 下，未修改。
- 原报告 notes/probes/device-root-probe.md 未再改动。

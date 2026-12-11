# Device root probe
- Time: 2026-11-02T19:13:53Z

## devices
```
/system/bin/sh: /home/rakan/dev/android-sdk/platform-tools/adb: inaccessible or not found
```

## su-id
```
uid=0(root) gid=0(root) groups=0(root),1004(input),1007(log),1011(adb),1015(sdcard_rw),1028(sdcard_r),1078(ext_data_rw),1079(ext_obb_rw),3001(net_bt_admin),3002(net_bt),3003(inet),3006(net_bw_stats),3009(readproc),3011(uhid),3012(readtracefs) context=u:r:ksu:s0
```

## su-help
```
KernelSU

Usage: su [options] [-] [user [argument...]]

Options:
    -c, --command COMMAND
                        pass COMMAND to the invoked shell
    -h, --help          display this help message and exit
    -l, --login         pretend the shell to be a login shell
    -p, --preserve-environment 
                        preserve the entire environment
    -s, --shell SHELL   use SHELL instead of the default /system/bin/sh
    -v, --version       display version number and exit
    -V                  display version code and exit
    -M, --mount-master  force run in the global mount namespace
    -g, --group GROUP   Specify the primary group
    -G, --supp-group GROUP
                        Specify a supplementary group. The first specified
                        supplementary group is also used as a primary group if
                        the option -g is not specified.
    -W, --no-wrapper    don't use ksu fd wrapper
        --ksu-no-new-privs 
                        Prevent this process (and its children) from privilege
                        re-escalation via KernelSU
    -Z, --context CONTEXT
                        Specify the SELinux context
```

## su-version
```
4.3.0:KernelSU
```

## toybox
```
/system/bin/toybox
[ acpi base64 basename blkdiscard blkid blockdev brctl cal cat chattr
chcon chgrp chmod chown chroot chrt cksum clear cmp comm cp cpio cut
date dd devmem df dhcp diff dirname dmesg dos2unix du echo egrep env
expand expr fallocate false fgrep file find flock fmt free freeramdisk
fsfreeze fsync getconf getenforce getfattr getopt gpiodetect gpiofind
```

## required-tools
```
/system/bin/chroot
/system/bin/unshare
/system/bin/mount
/system/bin/nsenter
/system/bin/getenforce
/system/bin/setenforce
```

## selinux
```
Enforcing
u:r:ksu:s0
```

## kernel
```
Linux localhost 6.12.69-android16-6-g242e1a07f878-ab15865446-4k #1 SMP PREEMPT Wed Jul 15 11:18:49 UTC 2026 aarch64 Toybox
Linux version 6.12.69-android16-6-g242e1a07f878-ab15865446-4k (kleaf@build-host) (Android (14043575, +pgo, +bolt, +lto, +mlgo, based on r536225) clang version 19.0.1 (https://android.googlesource.com/toolchain/llvm-project b3a530ec6537146650e42be89f1089e9a3588460), LLD 19.0.1) #1 SMP PREEMPT Wed Jul 15 11:18:49 UTC 2026
```

## namespaces
```
cgroup
mnt
net
time
time_for_children
uts
CapInh:	0000000000000000
CapPrm:	000001ffffffffff
CapEff:	000001ffffffffff
CapBnd:	000001ffffffffff
CapAmb:	0000000000000000
NoNewPrivs:	0
Seccomp:	0
Seccomp_filters:	0
```

## unshare-check
```
Toybox 0.8.13-android multicall binary (see toybox --help)

usage: unshare [-imnpuUr] COMMAND...

Create new container namespace(s) for this process and its children, allowing
the new set of processes to have a different view of the system than the
parent process.

```

## mount-check
```
tmpfs on /dev type tmpfs (rw,seclabel,nosuid,relatime,size=7686080k,nr_inodes=1921520,mode=755)
devpts on /dev/pts type devpts (rw,seclabel,relatime,mode=600,ptmxmode=000)
proc on /proc type proc (rw,relatime,gid=3009,hidepid=invisible)
sysfs on /sys type sysfs (rw,seclabel,relatime)
selinuxfs on /sys/fs/selinux type selinuxfs (rw,relatime)
tmpfs on /mnt type tmpfs (rw,seclabel,nosuid,nodev,noexec,relatime,size=7686080k,nr_inodes=1921520,mode=755,gid=1000)
/dev/block/sda10 on /metadata type f2fs (rw,lazytime,seclabel,nosuid,nodev,noatime,background_gc=on,nogc_merge,discard,discard_unit=block,user_xattr,inline_xattr,acl,inline_data,inline_dentry,flush_merge,barrier,extent_cache,mode=adaptive,active_logs=6,alloc_mode=reuse,checkpoint_merge,fsync_mode=posix,memory=normal,errors=continue,lookup_mode=perf)
/dev/block/dm-24 on / type erofs (ro,seclabel,nodev,relatime,user_xattr,acl,cache_strategy=readaround)
```

## app-presence
```
package:<app-path>/base.apk
```

## runtime-top
```
```

## Addendum

### Host ADB
```
List of devices attached
<serial> device product:PLK110 model:PLK110 device:OP60FFL1 transport_id:2

```

### App data top-level names
```
app_flutter
app_textures
app_webview
cache
code_cache
files
no_backup
shared_prefs
```

### Runtime-related directory names
```
/data/data/io.github.ccch1mneyyy.dsh_appn/data/data/io.github.ccch1mneyyy.dsh_app/files/runtimen/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfsn/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/etc/dsh-appn/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/opt/dshn/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/opt/dsh-gon/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/opt/dsh-appn/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/root/.dshn<runtime-tmp><runtime-tmp><runtime-tmp>```

### App identity
```
stat: '%n': No such file or directory
u0_a679:u0_a679:700
```

### Root process semantics
```
shell=13547
child=13548
```

### KernelSU manager identity
```
```

### Runtime owner summary
```
u0_a679:u0_a679:700
u0_a679:u0_a679:700
```




## chroot slice

### App process identity
```
pid=13853
/system/bin/app_process64
```

### Runtime binaries
```
-rwxr-xr-x 1 u0_a679 u0_a679 67952 2026-11-03 02:33 /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/usr/bin/id
lrwxrwxrwx 1 u0_a679 u0_a679    26 2026-11-03 02:33 /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/usr/local/bin/node -> ../../../opt/node/bin/node
/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/opt/node/bin/node
/system/bin/sh: /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/usr/local/bin/node: No such file or directory
```

### Host chroot id
```
uid=0(root) gid=0(root) groups=0(root),1004,1007,1011,1015,1028,1078,1079,3001,3002,3003,3006,3009,3011,3012
```

### Guest node identity
```
{"uid":0,"gid":0,"platform":"linux","arch":"arm64","execPath":"/usr/local/bin/node"}
```

## Verified chroot slice

- App process: running, kernel executable `/system/bin/app_process64` (pid omitted).
- Host `su chroot` `/usr/bin/id`: `uid=0(root)`.
- Guest Node identity: `{"uid":0,"gid":0,"platform":"linux","arch":"arm64","execPath":"/usr/local/bin/node"}`.
- `/usr/local/bin/node` resolves to `/opt/node/bin/node`; direct host execution of the symlink failed, guest execution succeeded.
- No mounts, writes, DSH startup, credentials, or user data were read.

## private mount namespace

Earlier inline ADB/SU probes produced misleading `mount: bad /etc/fstab` and
empty variables because the command text was reinterpreted across shells.
They did not indicate a mount failure. The corrected probe used a temporary
directory under `/data/local/tmp` and never touched the original app rootfs.

```
guest-mnt=mnt:[4026536964]
mount -o rprivate /: rc=1
propagation-ok: no shared/master fields remained on filtered root mounts
bind system/apex/dev/proc: all rc=0
apex linker present in tinyroot
chroot getprop rc=0, returned Android version 17
chroot cmd rc=0, Binder open failed due to missing /dev/binder
namespace exit rc=0
cleanup rc=0
remaining mounts after cleanup: 0
remaining probe paths: 0
```

`mount -o rprivate /` failed on this toybox version, but the filtered
`mountinfo` inside the new namespace showed no shared or master propagation
on the tested root paths. Bind mounts then succeeded, including the
recursive `/apex` mount, and `linker64` appeared under
`tinyroot/apex/com.android.runtime/bin`. `getprop` executed successfully,
while `cmd` failed because the binder device was not present in the tiny
root. That is expected given the mounted paths and does not indicate a
mount problem.

Temporary mounts were removed with normal and lazy unmounts. Host
`mountinfo` shows zero remaining mounts containing the probe path, and the
probe directory plus scripts were deleted.

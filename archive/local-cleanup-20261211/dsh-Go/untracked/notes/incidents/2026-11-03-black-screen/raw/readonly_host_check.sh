#!/system/bin/sh
echo linker:
ls -l /apex/com.android.runtime/bin/linker64 2>&1
echo linker-check-rc=$?
echo mountinfo:
grep -E '^/apex|^/system|^/dev|^/proc|(/apex|/system|/dev|/proc)' /proc/self/mountinfo 2>&1 | head -30
echo mount-help:
toybox mount --help 2>&1
echo rootfs-mountpoints:
ls -ld /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/apex /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/dev /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/proc /data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs/system 2>&1
echo mount-flags:
mount 2>&1 | head -10

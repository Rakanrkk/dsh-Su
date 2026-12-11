#!/system/bin/sh
# Only bind existing mountpoints, run read-only commands inside a private mount namespace.
# Outputs explicit exit codes. No DSH startup, no changes to the original app data.
ROOTFS=/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs
echo host-mnt=$(toybox readlink /proc/self/ns/mnt 2>&1)
unshare -m /system/bin/sh /data/local/tmp/dsh-go-namespace-probe-child.sh
rc=$?
echo namespace-probe-exit=$rc
exit $rc

#!/system/bin/sh
ROOTFS=/data/data/io.github.ccch1mneyyy.dsh_app/files/runtime/rootfs
echo guest-mnt=$(toybox readlink /proc/self/ns/mnt 2>&1)
echo apex-before=$(ls "$ROOTFS/apex" | wc -l)
echo linker-before=$(ls "$ROOTFS/apex/com.android.art/bin/linker64" 2>&1)
mount -o bind /apex "$ROOTFS/apex"; echo apex-bind-rc=$?
echo apex-after=$(ls "$ROOTFS/apex" | wc -l)
echo linker-after=$(ls "$ROOTFS/apex/com.android.art/bin/linker64" 2>&1)
mount -o bind /system "$ROOTFS/system"; echo system-bind-rc=$?
echo toolbox-after=$(ls -l "$ROOTFS/system/bin/toolbox" 2>&1)
echo chroot-toolbox:
chroot "$ROOTFS" /system/bin/toolbox; echo toolbox-rc=$?
echo chroot-getprop:
chroot "$ROOTFS" /system/bin/getprop ro.build.version.release; echo getprop-rc=$?
echo chroot-cmd:
chroot "$ROOTFS" /system/bin/cmd -l 2>&1 | head -20; echo cmd-rc=$?

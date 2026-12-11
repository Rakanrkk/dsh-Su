#!/usr/bin/env bash
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch

rm -rf /tmp/apatch-ramdisk
mkdir -p /tmp/apatch-ramdisk
cd /tmp/apatch-ramdisk
cpio -idm --quiet < "$AP/alos/comet/vendor_boot/alos-boot.cpio"

cat > fstab.qemu <<'EOF'
# dsh-Su APatch lab
/dev/block/sda1 /super emmc defaults defaults
system /system ext4 noatime,ro wait,logical,first_stage_mount
/dev/block/sdb1 /misc emmc defaults defaults
EOF

cp fstab.qemu system/etc/fstab.qemu
cp fstab.qemu first_stage_ramdisk/fstab.qemu
find . | cpio -o -H newc --quiet > "$AP/alos/comet/vendor_boot/alos-boot-normal.cpio"
ls -lh "$AP/alos/comet/vendor_boot/alos-boot-normal.cpio"

truncate -s 6200M "$AP/disks/super-wrapper.img"
sgdisk --clear "$AP/disks/super-wrapper.img" >/dev/null
sgdisk -n 0:2048:0 -c 0:super -t 0:0FC63DAF-8483-4772-8E79-3D69D8477DE4 "$AP/disks/super-wrapper.img"
sgdisk -p "$AP/disks/super-wrapper.img"

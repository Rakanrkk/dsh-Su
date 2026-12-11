#!/usr/bin/env bash
ADB=/home/rakan/dev/android-sdk/platform-tools/adb
SERIAL='adb-3B161S00AZT00000-auVv6N._adb-tls-connect._tcp'
"$ADB" -s "$SERIAL" shell "su -c 'for d in /data/local/tmp/dsh-su-probe.*; do [ -d \"\$d\" ] && umount -R \"\$d/tinyroot\" 2>/dev/null; done; rm -rf /data/local/tmp/dsh-su-probe.* /data/local/tmp/dsh-su-probe-parent.sh; echo cleanup-rc=\$?; ls -d /data/local/tmp/dsh-su-probe.* 2>/dev/null | wc -l'"

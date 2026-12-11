#!/usr/bin/env bash
ADB=/home/rakan/dev/android-sdk/platform-tools/adb
SERIAL='adb-3B161S00AZT00000-auVv6N._adb-tls-connect._tcp'
"$ADB" -s "$SERIAL" push /home/rakan/.cache/dsh-go/readonly_host_check.sh /data/local/tmp/dsh-go-readonly-host-check.sh >/dev/null
"$ADB" -s "$SERIAL" shell chmod 700 /data/local/tmp/dsh-go-readonly-host-check.sh
"$ADB" -s "$SERIAL" shell "su -c /system/bin/sh /data/local/tmp/dsh-go-readonly-host-check.sh; echo rc=\$?"
"$ADB" -s "$SERIAL" shell "rm -f /data/local/tmp/dsh-go-readonly-host-check.sh; echo cleanup-rc=\$?"

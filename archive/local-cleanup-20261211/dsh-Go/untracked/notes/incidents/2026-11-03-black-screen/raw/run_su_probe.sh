#!/usr/bin/env bash
ADB=/home/rakan/dev/android-sdk/platform-tools/adb
SERIAL='adb-3B161S00AZT00000-auVv6N._adb-tls-connect._tcp'
TMP=/data/local/tmp/dsh-su-probe-parent.sh
"$ADB" -s "$SERIAL" push /home/rakan/.cache/dsh-go/su_probe_parent.sh "$TMP" >/dev/null
"$ADB" -s "$SERIAL" shell chmod 700 "$TMP"
"$ADB" -s "$SERIAL" shell "su -c /system/bin/sh $TMP; echo outer-rc=\$?"
"$ADB" -s "$SERIAL" shell "su -c 'rm -rf /data/local/tmp/dsh-su-probe.* $TMP'; echo cleanup-rc=\$?"

#!/usr/bin/env bash
ADB=/home/rakan/dev/android-sdk/platform-tools/adb
SERIAL='adb-3B161S00AZT00000-auVv6N._adb-tls-connect._tcp'
"$ADB" -s "$SERIAL" push /home/rakan/.cache/dsh-go/ns_probe_parent.sh /data/local/tmp/dsh-go-namespace-probe-parent.sh >/dev/null
"$ADB" -s "$SERIAL" push /home/rakan/.cache/dsh-go/ns_probe_child.sh /data/local/tmp/dsh-go-namespace-probe-child.sh >/dev/null
"$ADB" -s "$SERIAL" shell chmod 700 /data/local/tmp/dsh-go-namespace-probe-parent.sh /data/local/tmp/dsh-go-namespace-probe-child.sh
"$ADB" -s "$SERIAL" shell "su -c /system/bin/sh /data/local/tmp/dsh-go-namespace-probe-parent.sh; echo outer-rc=\$?"
"$ADB" -s "$SERIAL" shell "rm -f /data/local/tmp/dsh-go-namespace-probe-parent.sh /data/local/tmp/dsh-go-namespace-probe-child.sh; echo cleanup-rc=\$?"

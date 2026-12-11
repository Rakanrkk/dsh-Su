#!/usr/bin/env bash
set -euo pipefail
AP=/home/rakan/dev/avd/profiles/apatch
file "$AP/ranchu/Image" "$AP/ranchu/kernel-ranchu"
echo "== Image Linux version =="
strings "$AP/ranchu/Image" | grep -m2 "Linux version" || true
echo "== kernel-ranchu Linux version =="
strings "$AP/ranchu/kernel-ranchu" | grep -m2 "Linux version" || true
ls -l "$AP/ranchu/Image" "$AP/ranchu/kernel-ranchu"
echo "== vanilla log size =="
wc -c /tmp/apatch-ranchu-vanilla-boot.log

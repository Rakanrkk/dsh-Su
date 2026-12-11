#!/bin/bash
TMPD=$(mktemp -d)
sed "218d;429,\$d" app/android/app/src/main/assets/root-runtime/supervisor.sh > "$TMPD/f.sh"
. "$TMPD/f.sh"
INSTANCE=inst CGDIR="$TMPD/cg"
exec 8>"$TMPD/test.fifo"
printf 'argv 1\0/usr/bin/env\0\0stop\n' > "$TMPD/input.bin"
relay_frame < "$TMPD/input.bin"
echo relay_rc=$?
exec 8>&-
rm -rf "$TMPD"
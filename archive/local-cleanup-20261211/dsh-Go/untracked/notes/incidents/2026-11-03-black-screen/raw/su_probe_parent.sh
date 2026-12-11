#!/system/bin/sh
# dsh-su namespace probe parent
set -u
UNIQ=dsh-su-probe.$(date +%s).$$
BASE=/data/local/tmp/$UNIQ
TINY=$BASE/tinyroot
mkdir -p "$TINY/system" "$TINY/apex" "$TINY/dev" "$TINY/proc" "$BASE/host"
echo probe-dir=$BASE

unshare -m /system/bin/sh -c '
  echo guest-mnt=$(toybox readlink /proc/self/ns/mnt)
  mount -o rprivate / 2>&1
  echo rprivate-rc=$?
  echo mountinfo-after:
  grep -E "^(/|/dev|/proc|/apex|/system) " /proc/self/mountinfo | head -20
  if grep -E "(shared|master)" /proc/self/mountinfo | grep -qE "^(/|/dev|/proc|/apex|/system) "; then
    echo propagation-still-shared
    exit 11
  fi
  echo propagation-ok
  mount -o bind /system '"$TINY"'/system; echo bind-system-rc=$?
  mount -o rbind /apex '"$TINY"'/apex; echo bind-apex-rc=$?
  mount -o bind /dev '"$TINY"'/dev; echo bind-dev-rc=$?
  mount -o bind /proc '"$TINY"'/proc; echo bind-proc-rc=$?
  echo apex-linker=$(ls '"$TINY"'/apex/com.android.runtime/bin/linker64 2>&1)
  chroot '"$TINY"' /system/bin/getprop ro.build.version.release; echo getprop-rc=$?
  chroot '"$TINY"' /system/bin/cmd -l 2>&1 | head -20; echo cmd-rc=$?
  echo probe-done
'; rc=$?
echo namespace-rc=$rc
exit $rc

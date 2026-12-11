#!/bin/bash
set -u
say(){ printf '%s\n' "$*"; }
fail(){ say FAIL:$*; exit 10; }
[ "$(getprop ro.kernel.qemu)" = 1 ] || fail not-emulator
su='/system/xbin/su root'
say "== identity"
$su id || fail no-root
say "== cgroup2 mount"
CGM=$(grep ' cgroup2 ' /proc/mounts | awk '{print $2}' | head -1)
say cgroup2-mount=$CGM
[ -n "$CGM" ] || fail no-cgroup2
[ -d "$CGM" ] && [ -w "$CGM" ] || fail cgroup2-not-writable
UNIQ=dsh-su-suki-$(date +%s)
CG=$CGM/$UNIQ
mkdir "$CG" || fail cgroup2-mkdir-failed
say cgroup2-group=$CG
[ -f "$CG/cgroup.kill" ] || fail no-cgroup.kill-file
say '== cgroup.kill'
sleep 300 &
CHILD=$!
echo "$CHILD" > "$CG/cgroup.procs" || fail cgroup.procs-write
MEMBERS=$(cat "$CG/cgroup.procs")
say cgroup-members=$MEMBERS
[ "$MEMBERS" = "$CHILD" ] || fail unexpected-members
echo 1 > "$CG/cgroup.kill" || fail cgroup.kill-write
sleep 1
kill -0 "$CHILD" 2>/dev/null && fail cgroup-kill-not-effective
say cgroup-kill=ok
wait "$CHILD" 2>/dev/null || true
rmdir "$CG" || fail cgroup-rmdir
say '== namespace + mountinfo'
PREFIX=/data/local/tmp/dsh-su-suki-ns-$(date +%s)
mkdir -p "$PREFIX/tiny/dev" "$PREFIX/hostshare" || fail mkdir-prefix
UNSHARE=$(command -v unshare || echo /system/bin/unshare)
say unshare=$UNSHARE
BB=/data/adb/magisk/busybox
if [ -x "$BB" ]; then MAKERPRIV="$BB mount --make-rprivate /"; HELPER=busybox
else
  [ -f /data/local/tmp/dsh-su-mkrp ] || fail helper-missing
  cp /data/local/tmp/dsh-su-mkrp "$PREFIX/mkrp" || fail helper-copy
  MAKERPRIV="$PREFIX/mkrp"; HELPER=ndk-c
fi
say helper=$HELPER
NSRC=0
 $UNSHARE -m /bin/sh -c "$MAKERPRIV || exit 20; cat /proc/self/mountinfo > $PREFIX/ns-mountinfo; awk 'BEGIN{bad=0} {for(i=7;i<=NF;i++){if(\$i==\"-\")break; if(\$i ~ /^(shared|master):/){bad=1}}} END{exit bad}' $PREFIX/ns-mountinfo || exit 22; mount -t tmpfs tmpfs $PREFIX/tiny/dev || exit 41; dd if=/dev/zero of=$PREFIX/hostshare.img bs=1M count=64 2>/dev/null || exit 46; make_f2fs $PREFIX/hostshare.img >/dev/null 2>&1 || exit 47; mount -t f2fs $PREFIX/hostshare.img $PREFIX/hostshare || exit 48; cat /proc/self/mountinfo > $PREFIX/ns-after-mounts; exit 0" || NSRC=$?



say ns-rc=$NSRC
[ "$NSRC" = 0 ] || fail namespace-inner
say '== mountinfo counts'
NSN=$(awk -v p="$PREFIX" 'index($5,p)==1{n++}END{print n+0}' "$PREFIX/ns-after-mounts")
say ns-internal-mounts=$NSN
[ "$NSN" -ge 2 ] || fail ns-mounts-too-few
HOSTN=$(awk -v p="$PREFIX" 'index($5,p)==1{n++}END{print n+0}' /proc/1/mountinfo 2>/dev/null)
say host-live-mounts=$HOSTN
[ "$HOSTN" = 0 ] || fail host-live-leak
say '== EOF/stdin control shell'
CTL=$PREFIX/ctl.sh
cat > "$CTL" <<'EOFCTL'
#!/bin/sh
on_stop(){
  echo "[dsh-su] 1 probe-uuid stopping"
  exit 0
}
trap on_stop TERM INT
while IFS= read -r line; do
  case "$line" in
    hello) echo "[dsh-su] 1 probe-uuid phase=launched" ;;
    stop)  echo "[dsh-su] 1 probe-uuid engine-exit"; exit 0 ;;
  esac
done
echo "[dsh-su] 1 probe-uuid engine-exit-EOF"
exit 0
EOFCTL
chmod +x "$CTL"
OUT=$PREFIX/ctl.out
$UNSHARE -m /bin/sh -c "$MAKERPRIV >/dev/null 2>&1 || exit 20; exec $CTL" < /dev/null > "$OUT" 2>&1
CTLRC=$?
say ctl-rc=$CTLRC
say ctl-out=$(cat "$OUT" | tr '\n' '|')
grep -q 'engine-exit-EOF' "$OUT" || fail eof-not-detected
say '== final host leak check'
HOSTN2=$(awk -v p="$PREFIX" 'index($5,p)==1{n++}END{print n+0}' /proc/1/mountinfo 2>/dev/null)
say host-final-mounts=$HOSTN2
[ "$HOSTN2" = 0 ] || fail host-final-leak
say '== cleanup'
rm -f "$PREFIX/hostshare.img"; rmdir "$PREFIX/tiny/dev" "$PREFIX/tiny" "$PREFIX/hostshare" 2>/dev/null || true
[ -d "$PREFIX" ] && rmdir "$PREFIX" 2>/dev/null
[ -d "$PREFIX" ] && { say cleanup=left-files:$PREFIX; rm -rf "$PREFIX"; }
say cleanup=clean
say ALL=PASS

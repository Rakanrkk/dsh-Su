#!/bin/bash
# Host mock smoke for the root supervisor script (protocol v1).
# Covers: hello event, argv frame roundtrip (empty/space/quote/backslash/newline/Chinese),
# stop path, exit-code consistency, final event match, no real cgroup needed.
set -u
SCRIPT_UNDER_TEST="${1:-$(dirname "$0")/../app/android/app/src/main/assets/root-runtime/supervisor.sh}"
TMP=$(mktemp -d)
trap "[ -n "${KEEP_TMP:-}" ] || rm -rf $TMP" EXIT
keep="${KEEP_TMP:-}"
PASS=0
FAIL=0

check() {
  local name=$1 expected=$2 actual=$3
  if [ "$expected" = "$actual" ]; then PASS=$((PASS+1)); echo "PASS $name"; else FAIL=$((FAIL+1)); echo "FAIL $name: expected=[$expected] actual=[$actual]"; fi
}

fake_cg="$TMP/cg"
mkdir -p "$fake_cg" "$TMP/rootfs/lib"
ENGINE_HELPER="$TMP/engine-helper.sh"
cat > "$ENGINE_HELPER" <<'EOT'
#!/bin/bash
# mock engine: read argv frame from stdin, write summary to stdout, exit with given status.
set -u
out="$MOCK_ENGINE_OUT"
status="${MOCK_ENGINE_STATUS:-0}"
header=
IFS= read -r header
case "$header" in
  argv\ *) argc=${header#argv } ;;
  *) exit 3 ;;
esac
args=()
i=0
while [ "$i" -lt "$argc" ]; do
  REPLY=
  IFS= read -r -d '' REPLY
  args+=("$REPLY")
  i=$((i + 1))
done
for a in "${args[@]}"; do
  printf '%s\n' "$a" >> "$out"
done
exit "$status"
EOT
chmod +x "$ENGINE_HELPER"
run_case() {
  local name=$1 engine_status=$2; shift 2
  local out="$TMP/engine-out-$name.txt"
  : > "$out"
  local instance="11111111-2222-3333-4444-55555555555$((PASS / 4 + 1))"
  local frame=""
  frame+="argv $#"$'\n'
  local a
  for a in "$@"; do frame+=$a$'\0'; done
  local control=$'stop\n'
  touch "$TMP/rootfs/loader"
  MOCK_ENGINE_OUT="$out" MOCK_ENGINE_STATUS="$engine_status" \
  DSH_SU_TEST_ENGINE="$ENGINE_HELPER" DSH_SU_TEST_FAKE_CG="$fake_cg" DSH_SU_TEST_DIR="$TMP" \
  bash "$SCRIPT_UNDER_TEST" run --protocol 1 --package test.pkg --app-uid 10150 \
    --instance "$instance" --rootfs "$TMP/rootfs" --loader "$TMP/rootfs/loader" --library-path "$TMP/rootfs/lib" \
    --cwd /root <<< "$frame$control" > "$TMP/stdout" 2> "$TMP/stderr"
  local rc=$?
  check "$name exit" "$engine_status" "$rc"
  check "$name final-event" "exit $engine_status clean" "$(grep -o "exit [0-9]* clean" "$TMP/stderr" | tail -1)"
  check "$name hello" "hello" "$(grep -o "hello" "$TMP/stderr" | head -1)"
  local expected=""
  for a in "$@"; do expected+="$a"$'\n'; done
  check "$name argv-roundtrip" "$expected" "$(cat "$out")"
}

run_case basic 0 "/usr/bin/env" "-i" "/bin/sh" "-c" "echo hi"
run_case empty-arg 0 "/usr/bin/env" "" "x"
run_case newline-arg 0 "/usr/bin/env" "$(printf 'a\nb')"
run_case quote-arg 0 '/usr/bin/env' "it's"
run_case backslash-arg 0 '/usr/bin/env' 'a\\b'
run_case chinese-arg 0 "/usr/bin/env" "中文"
run_case engine-exit37 37 "/usr/bin/env" "-i"

echo TMP=$TMP
echo "pass=$PASS fail=$FAIL"
exit $FAIL
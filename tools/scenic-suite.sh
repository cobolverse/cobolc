#!/usr/bin/env bash
# scenic-suite.sh [DIR] -- run cobolc's own test suite (tests/[0-9]*.c) the
# scenic way: C -> COBOL -> Rust (bin/c2rs -O0), instead of through GnuCOBOL.
# Same rules as tests/run.sh: exit 42, stdout equal to NAME.out, with
# NAME.in, NAME.args, NAME.env and NAME.files/ when present. Tests that need
# --wasi are skipped (the machine backend has no ACCEPT or file I/O yet).
# JOBS=n runs n at a time (default 4).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR="$(cd "${1:-$ROOT/tests}" && pwd)"
W="$ROOT/build/scenic-suite"; mkdir -p "$W"

one() {
    local src=$1 DIR=$2 W=$3 ROOT=$4
    local name; name="$(basename "${src%.c}")"
    local flags=() first; first="$(head -1 "$src")"
    if [[ "$first" == "// c2cob: "* ]]; then read -ra flags <<< "${first#// c2cob: }"; fi
    if [[ " ${flags[*]-} " == *" --wasi "* ]]; then printf '%-22s SKIP (needs --wasi)\n' "$name"; return; fi
    local extra=()
    for x in "$DIR/$name.cob" "$DIR/$name.cbl" "$DIR/$name.ll"; do [[ -f "$x" ]] && extra+=("$x"); done
    local t0=$SECONDS
    if ! (cd "$ROOT" && bin/c2rs -O0 ${flags[@]+"${flags[@]}"} "$src" ${extra[@]+"${extra[@]}"} -o "$W/$name") > "$W/$name.build.log" 2>&1; then
        printf '%-22s FAIL (build: %s)\n' "$name" "$(grep -m1 -iE 'error' "$W/$name.build.log" | head -c 160)"; return; fi
    local secs=$((SECONDS - t0))
    local input=/dev/null; [[ -f "$DIR/$name.in" ]] && input="$DIR/$name.in"
    rm -rf "$W/$name.cwd"; mkdir -p "$W/$name.cwd"
    [[ -d "$DIR/$name.files" ]] && cp -r "$DIR/$name.files/." "$W/$name.cwd/"
    local args=(); [[ -f "$DIR/$name.args" ]] && read -ra args < "$DIR/$name.args"
    local envs=(); [[ -f "$DIR/$name.env" ]] && mapfile -t envs < "$DIR/$name.env"
    (cd "$W/$name.cwd" && timeout 300 env ${envs[@]+"${envs[@]}"} "$W/$name" ${args[@]+"${args[@]}"} < "$input" > "$W/$name.stdout" 2> "$W/$name.stderr")
    local rc=$? why=""
    [[ $rc == 42 ]] || why="exit $rc"
    if [[ -f "$DIR/$name.out" ]] && ! cmp -s "$DIR/$name.out" "$W/$name.stdout"; then why="$why stdout differs"; fi
    if [[ -z "$why" ]]; then printf '%-22s PASS (built in %ss)\n' "$name" "$secs"
    else printf '%-22s FAIL (%s)\n' "$name" "$why"; fi
}
export -f one
ls "$DIR"/[0-9]*.c | xargs -P"${JOBS:-4}" -I{} bash -c 'one "$@"' _ {} "$DIR" "$W" "$ROOT" | sort | tee "$W/summary.txt"
pass=$(grep -c ' PASS' "$W/summary.txt"); fail=$(grep -c ' FAIL' "$W/summary.txt"); skip=$(grep -c ' SKIP' "$W/summary.txt")
echo "scenic suite: $pass passed, $fail failed, $skip skipped (need --wasi)"
[[ $fail == 0 ]]

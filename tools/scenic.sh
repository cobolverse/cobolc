#!/usr/bin/env bash
# scenic.sh [tests/scenic/x.c ...] -- build each program natively (cc) and
# the scenic way (bin/c2rs: C -> COBOL -> Rust), run both, and compare stdout
# and exit code. Prints one line per program with its size in each language.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CC="${CC:-cc}"
B="$ROOT/build/scenic"; mkdir -p "$B"
files=("$@"); [[ ${#files[@]} -gt 0 ]] || files=("$ROOT"/tests/scenic/*.c)
fail=0
# cobolc's runtime (printf, malloc, soft-float) rides along in every COBOL
# build, so it counts toward the COBOL column, as it does toward the Rust one
RT="$ROOT/runtime"
rtl=$(cat "$RT"/core.cob "$RT"/libcobolc.cob "$RT"/softfloat.cob | wc -l)
printf '%-12s %-6s %8s %8s %8s %6s\n' sample result "C" COBOL Rust "build"
for f in "${files[@]}"; do
    n="$(basename "$f" .c)"
    "$CC" -O1 -w -o "$B/$n.native" "$f" || { echo "$n: native build failed"; fail=1; continue; }
    t0=$SECONDS
    if ! "$ROOT/bin/c2rs" -k ${C2RS_FLAGS:-} "$f" -o "$B/$n.chain" 2> "$B/$n.err"; then
        printf '%-12s %-6s (chain build failed: %s)\n' "$n" FAIL "$(head -c 200 "$B/$n.err" | tr '\n' ' ')"; fail=1; continue
    fi
    secs=$((SECONDS - t0))
    "$B/$n.native" > "$B/$n.native.out"; rn=$?
    timeout 300 "$B/$n.chain" > "$B/$n.chain.out"; rc=$?
    if [[ $rn == $rc ]] && cmp -s "$B/$n.native.out" "$B/$n.chain.out"; then r=SAME; else r=DIFF; fail=1; fi
    printf '%-12s %-6s %8d %8d %8d %5ss\n' "$n" "$r" "$(wc -l < "$f")" "$(( $(wc -l < "$B/$n.chain.cob") + rtl ))" "$(wc -l < "$B/$n.chain.rs")" "$secs"
    if [[ $r == DIFF ]]; then
        echo "  exit codes: native $rn, chain $rc"
        diff "$B/$n.native.out" "$B/$n.chain.out" | head -10 | sed 's/^/  /'
    fi
done
exit $fail

#!/usr/bin/env bash
# get-cobol2rust.sh -- fetch cobol2rust (https://github.com/cobolverse/cobol2rust)
# at the commit pinned below into build/cobol2rust, and build cobfront, the
# COBOL parser its machine backend reads COBOL with. bin/c2rs uses it.
# Needs git, python3 and cargo.
set -euo pipefail
PIN=13d5b6974d5c01e8eb49c2ecbc8ac6835bcc30c1   # main, with the machine backend (cobol2rust#17)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
D="${COBOL2RUST:-$ROOT/build/cobol2rust}"
[[ -d "$D/.git" ]] || git clone -q https://github.com/cobolverse/cobol2rust "$D"
git -C "$D" fetch -q origin
git -C "$D" checkout -q --detach "$PIN"
"$D/tools/get-cobfront.sh"
echo "cobol2rust at $(git -C "$D" rev-parse --short=12 HEAD)"

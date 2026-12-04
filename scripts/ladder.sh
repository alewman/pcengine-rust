#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# The gate: the rungs of docs/ladder.md in order, stopping at the first failure (README "How it
# is proven" and docs/status.md have the counts).
#
#   scripts/ladder.sh            # fmt, clippy, cargo test; rung 1; the lockstep of all 277 cases
#                                # (rungs 2-5); the switches' effect (rung 5); save states (rung 6)
#   scripts/ladder.sh --faults   # and rung 7, the seeded faults (slow)
#
# Needs: the reference (scripts/fetch_pcenginepython.sh), Covell's test (scripts/fetch_covell.sh),
# LIB (the directory of the 179 HuCard .7z images), NO_INTRO_DIR (or SF2) for Street Fighter II',
# 7z. The reference's traces are kept in external/refcache, keyed by the reference's commit, so
# after a repin the first run regenerates them (about 25 minutes of 16 PyPy processes).
# Everything niced; JOBS parallel processes (default 8).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
export PYPY_GC_NURSERY="${PYPY_GC_NURSERY:-1M}"
JOBS=${JOBS:-8}
NICE="nice -n 19"
step() { printf '\n== %s\n' "$*"; }
[ -n "${LIB:-}" ] && [ -d "$LIB" ] || { echo "LIB must name the directory of the HuCard images" >&2; exit 1; }

step "0. format, lint (rustup stable), cargo test --release"
# fmt and clippy from rustup's stable toolchain when there is one (CI's may be newer).
STABLE=$(ls -d "$HOME"/.rustup/toolchains/stable-*/bin 2>/dev/null | head -1 || true)
LINT_CARGO=cargo
[ -n "$STABLE" ] && LINT_CARGO="env PATH=$STABLE:$PATH $STABLE/cargo"
$LINT_CARGO fmt --check
$NICE $LINT_CARGO clippy --release --all-targets --target-dir external/target-clippy-stable -- -D warnings
$NICE cargo build --release -q
TESTS=$($NICE cargo test --release 2>&1) || { printf '%s\n' "$TESTS" | tail -30; echo "cargo test: FAILED"; exit 1; }
echo "cargo test: $(printf '%s\n' "$TESTS" | grep -o '[0-9]* passed' | awk '{ n += $1 } END { print n }') tests pass"

step "1. the skeleton: Covell's CPU test, 60 frames"
$NICE scripts/rung1.sh

step "2-5. the lockstep gate, every case of scripts/cases.tsv against the reference"
$NICE python3 scripts/lockstep.py --reference-cache external/refcache --jobs "$JOBS" --quiet | tail -5

step "5. every switch and device changes a case"
$NICE python3 scripts/switch_effect.py | tail -3

step "6. save states: the round trip and the run-ahead pass on the 18 titles"
$NICE cargo test --release -q --test state 2>&1 | grep -E '^test result' | tail -1
$NICE python3 scripts/state_roundtrip.py --jobs "$JOBS" | tail -3

if [ "${1:-}" = "--faults" ]; then
    step "7. seeded faults (each caught, but for the recorded blind spots)"
    # The three recorded blind spots: faults on the board's VDC wait that no check sees
    # (docs/seeded-faults.md). The rung passes when exactly these are missed.
    RECORDED_MISSED="accesses-after-a-stop-made served-access-made-at-the-old-time wait-not-settled"
    FAULTS=$($NICE python3 scripts/seeded_faults.py --jobs "$JOBS") || true
    printf '%s\n' "$FAULTS" | tail -1
    MISSED=$(printf '%s\n' "$FAULTS" | sed -n 's/^\([^ :]*\).*: MISSED$/\1/p' | sort | tr '\n' ' ' | sed 's/ $//')
    if [ "$MISSED" != "$RECORDED_MISSED" ]; then
        printf '%s\n' "$FAULTS" | grep MISSED || true
        echo "rung 7: FAIL (missed: '$MISSED'; recorded: '$RECORDED_MISSED')"
        exit 1
    fi
    echo "rung 7: the missed faults are the recorded blind spots"
fi
step "ladder passed"

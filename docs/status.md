<!-- SPDX-License-Identifier: MIT -->
# Status

The gate is `scripts/ladder.sh` (added 2026-12-02), wrapping [ladder.md](ladder.md)'s rungs:
`cargo fmt --check` and `cargo clippy -D warnings` from rustup's stable toolchain, `cargo test
--release`, rung 1 (Covell's CPU test on the board), the lockstep of every case of
`scripts/cases.tsv` (rungs 2 to 5) as `scripts/lockstep.py --reference-cache external/refcache`,
`scripts/switch_effect.py` (rung 5), the save-state round trip and run-ahead pass (rung 6), and
with `--faults` the seeded faults (rung 7), which pass when exactly the three recorded blind
spots are missed. It stops at the first failure. It needs `LIB` (the 179 HuCard `.7z` images)
and `NO_INTRO_DIR` (Street Fighter II').

## 2026-12-07 (2): the reference's move checked, trace for trace

pcengine-python `2ce9079` (its `vdc/` moved to huc6270-python `bd8ac38`) was checked out with the
core installed from the sibling clone, and its traces of all 277 cases were made again into a
fresh cache (in a worktree of this repository, session scratch; `scripts/lockstep.py
--reference-cache <new>`, PyPy 7.3.23): **277 of 277 cases identical** to this board, and **all 277
new traces byte-identical** to `4fd534c`'s (case by case, the key suffix aside). The reference's
pin here stays `4fd534c` until huc6270-python is on GitHub (the fetch script installs the
reference's pyproject pins, and `2ce9079`'s names huc6270-python by its GitHub URL); repinning it
then needs no new traces in substance, only the cache under the new key.

## 2026-12-07: the VDC in its own crate, huc6270-rust `c9370fc`

Aubrey (2026-12-07): "extract the HuC6270". The reference's `vdc/` left pcengine-python for
huc6270-python (`bd8ac38`, with its history; pcengine-python `2ce9079` pins it), and this board's
`src/vdc/` left for huc6270-rust (`c9370fc`, with its history), which transcribes it and has its own
gate (80 generated lockstep cases against huc6270-python, 36 seeded faults). `2dc5e94` pins the
crate (by git revision; `scratch/local-github.env` until it is on GitHub), re-exports it as
`pcengine_rust::vdc`, passes the VCE's line geometry as the reference now does, implements the
crate's `RandomBits` for `PythonRandom`, and keeps the board's VDC options across a load (they are
configuration, outside the state, so a state's bytes are what they were). The seeded faults on
the VDC are made in a staged copy of the pinned crate (seeded-faults.md).

**The reference stays at pcengine-python `4fd534c`** for this run, so the gate shows the Rust side
alone: the board on the crate against the same traces as before. The reference's own move
(`2ce9079`) is checked apart: its traces regenerated case by case and compared byte for byte with
`4fd534c`'s (the entry above).

`source scratch/local-github.env; LIB=... JOBS=2 nice taskset -c 0-19,21-31 scripts/ladder.sh
--faults`, 2026-12-07, at `2dc5e94` (rung 7 rerun alone, `python3 scripts/seeded_faults.py --jobs 2`,
after the fix it records):

| Step | Result |
| --- | --- |
| fmt, clippy `-D warnings` (stable) | clean |
| `cargo test --release` | 65 tests pass (66 before: the VDC's unit test went with it to huc6270-rust) |
| 1 | Covell's CPU test, 60 frames, master clock 21,538,338, a picture every frame |
| 2-5 | **277 of 277 cases identical** |
| 5 | 38 of 38 switches and devices change at least one of their cases |
| 6 | `tests/state.rs` 12 pass; 18 of 18 titles: a loaded run continues the same, run-ahead equal |
| 7 | **66 caught, 3 missed: exactly the three recorded blind spots** (the 22 VDC faults made in the staged core, every one caught; a first run with the core copied by `git archive` kept the commit's file times, so cargo could keep a faulted core between faults: stopped, the script gives the copy fresh times, rerun) |

Execution fidelity only: nothing ran on a real console.

## 2026-12-04: socket 5's `PortDevice::next_due`, repinned to pcengine-python `4fd534c`

**The reference** moved from `62d878c` to `4fd534c`: `7b17f76` adds socket 5's
`PortDevice.next_due()` (the earliest master clock at which a port device's state or pins may
change with no CPU access; `None`, the default, = every cycle; `NEVER` = nothing scheduled) and
the board honours it (catches the device up at the first advance that reaches it, before an
access to its pages and before a reset); the rest is the SPDX lines, m2_refs' late lookup, a
licence clean-up of tests, and status rows. Proposed by pcengine-rust-fast's docs/not-kept.md
("Coarser catch-up of the CD unit"). `8cd7a58` transcribes it: the trait's default method and
`NEVER` (sockets.rs), `Board::settle`, `port_before_access` and `reset` (board.rs), the
reference's `AlarmPort` fake and its three tests (tests/sockets.rs; the lines are logged after
every cycle, the reference logs each change), and a lockstep device on both sides,
`lockstep-port-due` (`LockstepPort` answering its next IRQ2 edge; `scripts/pce_trace.py` and
`src/fake_devices.rs`), with two cases, `sock-portdue-lazers` and `sock-portdue-probe`. Three
seeded faults: the board a cycle late (rung 5), no catch-up before an access, none before a
reset (both `cargo test`).

**The reference cache** was regenerated into a fresh `external/refcache` (in a worktree; the
`62d878c` cache stays where it was). All 275 earlier cases' new traces are byte-identical to the
`62d878c` ones (case by case, the key suffix aside), and the two `sock-portdue-` traces are
byte-identical to their `sock-port-` twins: on the reference, a device whose answer is honoured
gives the trace of the same device caught up every cycle.

`LIB=... JOBS=8 nice taskset -c 0-19,21-31 scripts/ladder.sh --faults` (`LIB`: the 179 images,
repacked as `.7z` from the No-Intro sets under `NO_INTRO_DIR`, the same bytes as before by the
traces above; rustc 1.93.1, clippy from rustup stable, the reference on PyPy 7.3.20), 2026-12-04,
at `8cd7a58`, log `external/logs/ladder-2026-12-04.log` (not committed):

| Step | Result |
| --- | --- |
| fmt, clippy `-D warnings` (stable) | clean |
| `cargo test --release` | 66 tests pass |
| 1 | Covell's CPU test, 60 frames, master clock 21,538,338, a picture every frame |
| 2-5 | 277 of 277 cases identical |
| 5 | 38 of 38 switches and devices change at least one of their cases |
| 6 | `tests/state.rs` 12 pass; 18 of 18 titles: a loaded run continues the same, run-ahead equal |
| 7 | 66 caught, 3 missed: exactly the three recorded blind spots ([seeded-faults.md](seeded-faults.md)) |

Ladder passed (exit 0); about 1 h 50 min on a loaded machine (load 40-60), most of it the
reference cache and the seeded faults. Execution fidelity only: nothing ran on a real console.

## 2026-12-02: repinned to pcengine-python `62d878c` and huc6280-rust `4e6747d`

**The reference** moved from `2a3768f` to `62d878c`: seven commits of the GPL clean-out and
author-respect passes (No-Intro cards through `NO_INTRO_DIR`, GPL tools through
`EMU_TOOLS_GPL`/`EMU_TOOLS_GPL2`, closed-box pins removed, mesen2-runner 0.2.0, a VCE remark
from a set-aside source removed from the docs). `git diff 2a3768f 62d878c -- src` is empty, and
`scripts/pce_trace.py` (this repository's) is unchanged. The reference still pins huc6280-python
`03d1247`, whose core is huc6280-python `684ec86`'s (one docstring apart). The venv was
reinstalled (`scripts/fetch_pcenginepython.sh "" ../pcengine-python`): the checkout at
`62d878c`, clean; huc6280-python `03d1247` and 6502-python `58d6d32` (pip's `direct_url.json`).

**The core** moved from huc6280-rust `1bb840d` to `4e6747d` (its repin to huc6280-python
`684ec86` and its new `scripts/ladder.sh`; no code change but a doc comment). Until huc6280-rust
`4e6747d` is on GitHub, cargo fetches it from the sibling clone with `scratch/local-github.env`
sourced (git's `insteadOf`; the pin is tested exactly as written).

**The three changed reference tests** are not transcribed, none being a behaviour test of the
board:

- `tests/test_card_mappers.py`: only the real Street Fighter II' card's path changed (from a
  machine path to `$NO_INTRO_DIR`). That test reads the user's card; this repository's
  `tests/cards.rs` transcribes the synthetic-image tests, and the real card runs in the lockstep
  (`map-` cases, by `$NO_INTRO_DIR` since 2026-11-19).
- `tests/test_presses.py`: the new test covers `presses.contract_input`, which writes a press
  list as emu-tools' input script for the referees. Tooling: the board's press handling
  (`src/trace.rs`) is unchanged.
- `tests/test_psg_referees.py`: how the Mednafen PSG referee is found (`EMU_TOOLS_GPL`).
  Tooling (a referee's command line).

**The reference cache.** `lockstep.py` keys every cached trace by the reference's commit, so the
repin needs new traces whatever changed. The old cache was moved aside to
`external/refcache-2a3768f` (not deleted) and the first ladder run regenerated
`external/refcache` from `62d878c`. All 275 new traces are byte-identical to the old ones (case
by case, the key suffix aside): the reference's behaviour did not move.

`nice taskset -c 24-31 scripts/ladder.sh --faults` (`LIB` the 179-image library, `JOBS=8`;
rustc 1.93.1, clippy from rustup stable, the reference on PyPy 7.3.20), 2026-12-02, log
`external/logs/ladder-2026-12-02.log` (not committed):

| Step | Result |
| --- | --- |
| fmt, clippy `-D warnings` (stable) | clean |
| `cargo test --release` | 63 tests pass |
| 1 | Covell's CPU test, 60 frames, master clock 21,538,338, a picture every frame |
| 2-5 | 275 of 275 cases identical (84,200 frames) |
| 5 | 37 of 37 switches and devices change at least one of their cases |
| 6 | `tests/state.rs` 12 pass; 18 of 18 titles: a loaded run continues the same, run-ahead equal |
| 7 | 63 caught, 3 missed: exactly the three recorded blind spots on the board's wait (`served-access-made-at-the-old-time`, `wait-not-settled`, `accesses-after-a-stop-made`; [seeded-faults.md](seeded-faults.md)) |

Ladder passed (exit 0); about 85 minutes, most of it regenerating the reference cache.

Nothing here was run on a real console: every count is equivalence with the reference
(execution fidelity), not hardware accuracy.

# Lessons from the Elwro 800, Z88, CA80 and MERA-400 cores

[Polski](LESSONS.pl.md)

Things that cost time once. Each has a place in the kit, so it should not cost time again.

## Design
- **One clock, clock enables.** Every core runs on a single PLL clock; slower parts use enables. A divided clock
  breaks timing analysis and the simulator alike.
- **Keep the machine apart from the MiSTer.** `rtl/<core>.sv` knows nothing of `sys/`; `emu` only wires it. The
  simulator runs the machine alone, so whatever sits in `emu` is tested only on the real MiSTer. Keep `emu` thin.
- **T80:** during the first opcode fetch after reset `IORQ_n` is low together with `MREQ_n`. Interrupt
  acknowledge = IORQ and M1 *and MREQ_n high*. Its registers change only on the enables: multicycle constraint.
- **SDRAM boards take DQMH/DQML from `SDRAM_A[12:11]`**, not from the DQM pins. Put the byte masks there in the
  READ/WRITE command (0 for reads), or every byte write also overwrites the other byte of the word.
  Usual clocking: `SDRAM_CLK` = inverted clock through `altddio_out`, nCS = 0, CKE = 1, CAS latency 2.
- **boot.rom arrives during reset** (`ioctl_index` 0): the logic that stores it must work while reset is active.
- **Menu settings live in `config/<NAME>.CFG`** on the card. A test must remove it to start from the defaults.
  After an OSD reset the old configuration stays in memory; load the core again to read a changed one.

## Simulation
- **A model that answers at once hides mistakes.** The SD card and SDRAM models in the kit answer late and take
  the data away early, as the real things do.
- **The picture is the last complete frame**, not the state at the end of the run: let the run last one frame
  longer than the event you want to see (`sim/test_core.py`, test_keyboard).
- **Internal signals** are read through `t->rootp->core__DOT__signal`. Verilator may optimise a signal away:
  mark it `/* verilator public */`. For a gate-level design with feedback loops (MERA-400 CPU) build with
  `--public-flat-rw` (`SIM_VFLAGS` in `core.mk`): without it the loops resolve differently and tests fail.
- **Compare with an emulator** where one exists (MERA-400 against em400: same program, same keys, same output).
- **Verilator reads no VHDL:** convert with GHDL (`tools/vhdl2v.sh`); Quartus keeps the VHDL.
- **Paths in `$readmemh`** are relative to the project folder for Quartus, so the simulator is always started
  from the project folder (the Makefile and `simtest.py` do that).

- **Verilator threads do not help a design of this size**: the Elwro model (a Z80 with its peripherals) ran 100
  frames in 14 s on one thread, 17 s with `--threads 2` and 20 s with `--threads 4` (Apple M-series). What makes
  a slow model pleasant in a window is a saved state after the boot (`--savable`), made again when the simulator
  is newer than the file.
- **A core moved from Linux may not compile elsewhere**: Linux-only calls (`SOCK_NONBLOCK`, `SOCK_CLOEXEC`,
  `accept4`) stopped the Elwro simulator on macOS although every tool was there. `make check` on each computer
  finds that; `mister-doctor` checks tools only.

## Compilation
- **Never add files in the Quartus window**: it rewrites the `.qsf`. Sources go into `files.qip` by hand.
- **Compile a copy.** Two compilations in one folder spoil each other's `.qsf`; `tools/compile.sh` copies the
  project to `~/.cache/<name>-build` and allows one compilation per core at a time.
- **Check timing after every compilation.** `make build` prints the worst slack and returns 3 when it is negative;
  `make release` refuses such a build.
- A full compilation takes 10-30 minutes alone, and far longer when several run at once (the skeleton took
  80 minutes next to four others on 16 cores): test in the simulator first, and do not start compilations together.

## The real MiSTer
- **It is shared.** Before loading a core `/tmp/CORENAME` must say `MENU` (the tools check); go back to the menu
  when done (`make menu`); leave other cores' files alone.
- **Commands:** `echo "load_core <rbf>" > /dev/MiSTer_cmd`, `echo screenshot > /dev/MiSTer_cmd`. The FIFO is made
  anew on every core load: a writer must never block on it.
- **Screenshots do not show the OSD.** Drive the menu blind with `make keys`: `{f12}` opens it with the cursor on
  the first line; in the file browser the cursor is not on the first file, type the first letter of the name.
  Check that an image is mounted with `ls -la /proc/$(pidof MiSTer)/fd`.
- **The debug strip** (`rtl/video.sv`, `tools/strip.py`): 40 signals as coloured squares at the top of the
  picture, read back from a screenshot. The cheapest logic analyser; switch it off by default before a release.
- **Self-test ROMs:** a small program that tests memory or a device and shows the result on the screen finds
  hardware faults quicker than the original system does (Z88: `tools/selftest`).
- **The card is slow** (about 7 MB/s, exFAT): copy big files in the background with large blocks
  (`curl | dd bs=16M oflag=direct`). exFAT drops a dot at the end of a name.
- The root file system is read-only: logs go to `/tmp`.

## Repository and release
- **No ROMs or other people's software in the repository.** `boot.rom` from the SD card; a `get_<name>_*.sh`
  script downloads with a fixed commit and a checksum and never replaces an existing file. Check the licence of
  every borrowed module (tape code under GPL-3 made the Elwro core GPL-3).
- **A released `.rbf` is never replaced**: new date, new file; `tools/make_db.py` writes `db.json` for the
  Downloader; the id in it never changes. `downloader_<NAME>_MiSTer.ini` is the drop-in for users.
- **Registration** as a new core: an e-mail to newcores@misterfpga.org, sent by the author
  (drafts: `docs/registration-email.txt` in the CA80, Z88 and MERA-400 cores).
- Always write down what was tested in simulation, on the real MiSTer, or not at all.

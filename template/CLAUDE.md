# MyCore for MiSTer: working rules

Made from `~/dev/mister-kit` (skeleton, shared tools, lessons from the earlier cores: read
`~/dev/mister-kit/docs/LESSONS.md` before designing memory, CPU glue or disk access).

## Layout
- `MyCore.sv`: the MiSTer side (`emu`: menu, hps_io, PLL). `rtl/mycore.sv`: the machine, free of `sys/`.
  The simulator runs the machine only, so everything worth testing belongs in `rtl/`.
- `core.mk`: name, top module, clock, GitHub id. `files.qip`: every source for Quartus, added by hand.
- `sim/tb.cpp` + `sim/test_*.py`: test bench and tests of this core. `tools/live_test.sh`: test on the MiSTer.
- Shared, do not edit here (change in mister-kit, then `make sync-apply`): `Makefile`, `tools/` except
  `live_test.sh`, `.vscode/` except `launch.json`, `sim/lib/`, `sys/`.

## Daily commands (`make help` lists all)
`make test` (simulator, pytest) · `make run` (window) · `make wave MS=200` (waveforms) · `make lint` ·
`make build` (Quartus in docker, prints timing) · `make deploy` · `make shot` · `make live` · `make menu`.

## Rules
- Simulation first: a change is tested in the simulator before it is compiled for the FPGA.
- Code, comments, commit messages and the OSD menu in English. README and documents in English and Polish
  (`X.md` + `X.pl.md`).
- Never put ROMs, disk images or other people's software in the repository: `boot.rom` comes from the SD card
  (`games/MyCore/`), downloads go through a `get_*.sh` script with checksums. Never change original ROMs or
  programs. Other people's repositories used as reference live in git-ignored `zrodla/`.
- Check timing after every compilation (`make build` prints it and returns 3 when it is not met).
- Always say what was tested in simulation, what on the real MiSTer, and what not at all.
- After a change to the build or the test bench, and on every computer the core is worked on: `make check`
  (the tools, the simulator, the short tests) and `make lint`. Say in the commit where they were run.
- `tools/live_test.sh` is not finished until it has run once on the real MiSTer and its pictures were looked at:
  a test that only checks that a screenshot exists says "ok" over a syntax error on the screen. Until then say
  in the README that the live test is untried.
- The MiSTer is shared with other sessions. The tools refuse to load a core unless `/tmp/CORENAME` is `MENU`
  or this core, and they claim the MiSTer for this session (`make status` shows the claim); never use `FORCE=1`
  unless the user said the MiSTer is yours. Run `make menu` when done: it also gives up the claim.
  Leave other cores' files on the card alone.
- A released `.rbf` is never replaced: a new release is a new date (`make build DATE=YYYYMMDD`, `make release`).
- Commit and push only when asked. Registration in MiSTer only when asked.

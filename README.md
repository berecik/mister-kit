# mister-kit: a workshop for MiSTer FPGA cores

[Polski](README.pl.md)

Everything that the Elwro 800, Z88, CA80 and MERA-400 cores each built for themselves, in one place: a skeleton
core that works from the first minute, a simulator library, and tools to compile, deploy and test on the MiSTer.

    bin/mister-doctor                  # is this computer ready?
    bin/mister-new Odra --with t80     # new core in ~/dev/odra-mister
    cd ~/dev/odra-mister
    make test                          # simulator tests (8 pass in the skeleton)
    make run                           # the core in a window, keys from this keyboard
    make build                         # Quartus in docker -> build/Odra_YYYYMMDD.rbf + timing report
    make deploy                        # copy to the MiSTer and start it
    make live                          # test on the MiSTer with screenshots; back to the menu at the end

## What is here

| | |
|---|---|
| `bin/mister-new` | makes a new core from `template/` (renames everything, optional parts, `git init`) |
| `bin/mister-sync` | brings the shared files of a core up to date with the kit |
| `bin/mister-doctor` | checks the tools, the docker images and the MiSTer |
| `bin/mister-vscode` | prepares Visual Studio Code: extensions and the kit's tasks in every window |
| `template/` | the skeleton: a complete core called MyCore; it can be tested in place (`cd template && make test`) |
| `parts/` | T80 (Z80), SDRAM controller with its simulator model: see [parts/README.md](parts/README.md) |
| `docs/LESSONS.md` | [what the earlier cores taught](docs/LESSONS.md) |

## The skeleton

A core made by `mister-new` simulates, compiles and runs before a line is changed. It shows colour bars, a square
moved by the arrow keys, sounds a tone while a key is held, and shows the last key code and the checksum of a
loaded file on the debug strip, so the first run on the MiSTer proves the keyboard, file loading, picture and sound.

    Odra.sv            emu: menu (CONF_STR), hps_io, PLL. Thin: the simulator does not see it
    rtl/odra.sv        the machine, free of sys/. This is what the simulator runs
    rtl/video.sv       video timing and the debug strip
    core.mk            name, top module, clock, GitHub id       files.qip   sources for Quartus
    sim/tb.cpp         test bench of this core (about 30 lines; the rest is sim/lib/mister_sim.h)
    sim/test_core.py   the tests (pytest)                        sim/lib/    shared simulator library
    tools/             shared: compile.sh report.sh mister.sh mister_keys.py strip.py release.sh make_db.py vhdl2v.sh
    tools/live_test.sh the test of this core on the real MiSTer
    CLAUDE.md          the working rules, for Claude sessions
    docs/ roms/ releases/ README.md README.pl.md .vscode/

## Testing and debugging on this computer

- **`make test`**: every test runs the simulator with a script of timed actions and checks the picture, the
  debug strip and the report line. Pictures and logs stay in `sim/out/`.
  `sim/obj_dir/sim --ms 300 --keys "50:a,+100:enter,+50:load:prog.bin,+100:type:PRINT 1" --png out.png`
- **`make run`**: the picture live in a window (SDL2), keys from the PC keyboard, F12 saves `window.png`.
  The title shows the speed against the real machine (the skeleton reaches about 20%).
- **`make wave MS=200 ARGS='--from 40 --to 60 --keys 45:a'`**: waveforms of every signal to `sim/out/wave.fst`,
  opened in GTKWave (or Surfer). `--from`/`--to` keep the file small.
- **`make debug`**: the test bench under gdb. CPU traces, I/O logs and the like go into `sim.on_clock` in
  `sim/tb.cpp` (see `test_ca80.cpp` in the CA80 core for TRACE and IOLOG).
- **`make lint`**: strict Verilator check.
- The library also gives PS/2 keys by name, `type:text`, files as hps_io sends them, sound to WAV (`--wav`),
  and an SD card model that answers late (`msim::SdModel`).

## The real MiSTer

`tools/mister.sh` (through `make status|deploy|shot|keys|put|menu`) refuses to touch the MiSTer unless it shows
its menu or this very core: it is shared between sessions. `make shot` fetches a screenshot and decodes the
debug strip in it; `tools/live_test.sh` checks the strip automatically, so a live test gives ok/FAIL lines.

## Release

`make build DATE=YYYYMMDD`, test, then `make release`: copies the build to `releases/` (never over an old file,
never when timing is not met) and writes `db.json` for the MiSTer Downloader.

## Editor

**Recommended: Visual Studio Code.** The work is mostly SystemVerilog with a C++ test bench, Python tests and
waveforms, and VS Code is the editor where all four are well served for free. `bin/mister-vscode` prepares it on
a computer (run it once, and again after an update of the kit):

- installs the extensions: SystemVerilog with Verilator lint as you type (`mshr-h.veriloghdl`), C++ through
  clangd (`llvm-vs-code-extensions.vscode-clangd`; the kit writes `compile_commands.json`), Python with pytest in
  the test panel (`ms-python.python`, `ms-python.debugpy`), a debugger for the test bench (`vadimcn.vscode-lldb`),
  waveforms inside the editor (`lramseyer.vaporview`), buttons in the status bar for tasks (`actboy168.tasks`);
- adds three tasks that are there in every window: **MiSTer kit: new core** (asks for the name and the parts,
  then opens the new core), **MiSTer kit: check this computer**, **MiSTer kit: open the kit**.

Every core carries its own setup in `.vscode/`: every `make` target is a task (Terminal > Run Task, or F1 and
"Tasks: Run Task"), grouped as `sim:`, `Quartus:`, `MiSTer:`, `release:`, `kit:`. Ctrl+Shift+B builds the
simulator, "Run Test Task" runs the simulator tests; errors of Verilator and of the C++ compiler land in the
Problems panel. The main actions are also buttons in the status bar at the bottom: **Sim, Test, Run, Lint,
Quartus, MiSTer, Deploy, Shot, Live, Menu** (a core adds its own with a `core: ...` task that has
`"options": {"statusbar": {"hide": false, "label": "..."}}`). F5 runs the core in a window; the other entries of
Run and Debug debug it. The buttons extension shows the tasks of your other projects as buttons too; put
`"tasks.statusbar.default.hide": true` in your user settings if you do not want that. `make wave` run from a task opens the waveforms in VaporView.
Your `settings.json` and key bindings are not touched.

With the live screen: F5 has "Run the core in a window" and "Debug the core in a window"; the tasks
`sim: run in a window`, `... with this file` (loads the file open in the editor, `make run FILE=...`) and
`... (make variables)` do the same without the debugger. A core adds tasks of its own to `.vscode/tasks.json`
with a label that starts with `core:` (inputs with an id that starts with `core`); `mister-sync` keeps those and
replaces the rest. `launch.json` belongs to the core.

For a SystemVerilog formatter and go-to-definition add Verible (`yay -S verible-bin`, on a Mac
`brew install chipsalliance/verible/verible`).

## More than one computer

The kit works on Linux and on macOS. Quartus needs an x86-64 computer, so a Mac or an ARM board sends the
compilation to one: put the ssh name of that computer in `~/.config/mister-kit/local.mk`:

    BUILD_HOST = paul

`make build` then copies the sources there, runs Quartus in its docker and fetches the `.rbf` and the reports
back; everything else (simulator, tests, the MiSTer) runs on the computer you sit at. The same file can hold
`KIT = folder` when mister-kit is not in `~/dev/mister-kit`. On a Mac: `brew install verilator sdl2 pkgconf`,
`python3 -m pip install --user --break-system-packages pytest`; `bin/mister-doctor` lists what is missing.

**If you prefer to stay in JetBrains: CLion.** It debugs the C++ test bench best (open the folder; it reads
`compile_commands.json`), runs Makefile targets from the gutter and has Python through a plugin. Its weak side
is SystemVerilog: there is no built-in support, only a plugin for highlighting, or Verible through the LSP4IJ
plugin; waveforms stay in GTKWave. PyCharm and RustRover add nothing for this work.

## Cores older than the kit

Elwro 800 uses the kit since 2026-12-27; Z88, CA80 and MERA-400 keep their own scripts. Moving one over does not
need a new test bench: add `core.mk`, take `Makefile`, `tools/`, `sim/lib/` and `.vscode/`
(`mister-sync --apply`), and name the old test bench and test runner in `core.mk` (`SIM_TB`, `TEST_CMD`,
`RUN_CMD`, `WAVE_CMD`, `SIM_EXTRA`, `SIM_DEPS_EXTRA`; rules for generated sources and small test benches go to
`sim/gen.mk`). A core whose releases live in a separate public repository sets `RELEASE_REPO` and `DB_SCRIPTS`.
`core.mk` of the skeleton lists all of these, with `CHECK_CMD`, `TEST_HELP`, `RUN_HELP`, `WAVE_HELP`,
`CLEAN_EXTRA`. A test bench with its own main loop gets the live window from `msim::Window` in
`sim/lib/mister_sim.h` (it needs no `Sim`). Warnings of `make lint` that the core accepts go to `sim/lint.vlt`,
by file and rule. **The move is finished when `make check` and `make lint` pass on every computer the core is
worked on** (`make check`: the tools, the simulator, the short tests); say in the commit where they were run.
The same for `tools/live_test.sh` of the core: run it once on the real MiSTer and look at its pictures before
committing it (the first Elwro live test typed BASIC the wrong way and still said "ok").

## Sharing the MiSTer

`deploy`, `keys`, `put`, `live` and `menu` work only when the MiSTer shows its menu or this very core, and
`shot` only when this very core runs. Sessions that use the kit also claim the MiSTer: the first of these
commands leaves `/tmp/mister-kit.lock` on it (core@computer), `make menu` removes it, and another session's claim
younger than 4 hours stops the commands. `make status` shows both. Cores with scripts of their own do not know
the claim. `FORCE=1` overrides everything; use it only when the MiSTer is yours.

## Tested

In the simulator and on this computer (2026-12-27): `mister-new` (also with `--with t80,sdram`), the 8 tests of
the skeleton, lint, waveform recording, the window (on a hidden X display, with keys), `mister-doctor`,
`mister-sync`, the SD card model (a block read and a block written back by a test module), the deploy scripts
against a stand-in for the MiSTer (they refuse while another core runs), and the Quartus compilation of the skeleton with its timing report.
On the real MiSTer (2026-12-27): `make status`, `deploy`, `shot`, `keys`, `menu` and `make live` with the skeleton
(3 checks of the debug strip in screenshots passed; the square moved with the arrow keys). Sound was not listened to.
Not tested on the MiSTer: `make put`, loading a file through the OSD menu, boot.rom.
On a Mac (rachel, 2026-12-27): `mister-doctor`, `mister-new --with t80,sdram` (GHDL in docker under emulation),
the 8 tests, lint, `make status`, and `make build` through `BUILD_HOST` (the copy, Quartus on paul, the fetch and
the report worked; Quartus itself found nothing to recompile, because paul had compiled the same sources before).
VS Code: the extensions installed on both computers; on paul the task list was seen in VS Code (all tasks of the
skeleton and the three user tasks). Not tried: running the tasks and the debugger from inside VS Code, VS Code on
the Mac beyond installing the extensions, `make run` and `make debug` on the Mac.
Second round (2026-12-27, after the Elwro session tried every target on the Mac): `msim::Window` in a window on
a hidden display on paul (keys arrive, F12 saves the picture); the claim on the MiSTer against a stand-in (second
session refused, old claim replaced, two sessions at once: one wins, `menu` frees); `keys` with quotes in the
text; `make check`; `mister-sync` keeping `core:` tasks. On the real MiSTer only `status` and the refusals were
run in this round, because other cores were running. Not tried: `msim::Window` on the Mac, the new F5
configurations inside VS Code.
Third round (2026-12-27, on the Mac, with the skeleton and the Elwro core): `make check`, `make lint` and
`make run` of the skeleton; `msim::Window` on macOS, in the skeleton and in Elwro's own main loop with a picture
that changes size (scripted keys; nobody typed by hand); `make live` with Elwro on the real MiSTer, the first
real use of the claim; the status-bar buttons were added and the extension installed. Not tried: clicking the
buttons and F5 inside VS Code.
Not tested at all: `db.json` with a real GitHub repository and the Downloader.

## License

GPL-3.0 ([LICENSE](LICENSE)). The T80 processor in `parts/T80` has a BSD-style licence, and the MiSTer framework in
`template/sys` has its own notices: see the file headers.

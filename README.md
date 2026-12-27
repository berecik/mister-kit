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

**Recommended: Visual Studio Code** (`sudo pacman -S code`). The work is mostly SystemVerilog with a C++ test
bench, Python tests and waveforms, and VS Code is the editor where all four are well served for free:
SystemVerilog with Verilator lint as you type (`mshr-h.veriloghdl`), C++ through clangd (the kit writes
`compile_commands.json`), pytest in the test panel, waveforms inside the editor (`lramseyer.vaporview` opens
`sim/out/wave.fst`), a debugger for the test bench (`vadimcn.vscode-lldb`), and every `make` target as a task
(Ctrl+Shift+B = Quartus build, "Run Test Task" = simulator tests). The skeleton carries this setup in `.vscode/`;
VS Code offers to install the recommended extensions when the folder is opened. For a SystemVerilog formatter and
go-to-definition add Verible: `yay -S verible-bin`.

*The `.vscode/` files were written by hand and checked as valid JSON, but not tried in VS Code itself.*

**If you prefer to stay in JetBrains: CLion.** It debugs the C++ test bench best (open the folder; it reads
`compile_commands.json`), runs Makefile targets from the gutter and has Python through a plugin. Its weak side
is SystemVerilog: there is no built-in support, only a plugin for highlighting, or Verible through the LSP4IJ
plugin; waveforms stay in GTKWave. PyCharm and RustRover add nothing for this work.

## The four earlier cores

They keep their own scripts and are not touched by the kit. Moving one over means: add `core.mk`, take
`Makefile`, `tools/` and `sim/lib/` (`mister-sync --apply`), and port its test bench to `mister_sim.h`.

## Tested

In the simulator and on this computer (2026-12-27): `mister-new` (also with `--with t80,sdram`), the 8 tests of
the skeleton, lint, waveform recording, the window (on a hidden X display, with keys), `mister-doctor`,
`mister-sync`, the SD card model (a block read and a block written back by a test module), the deploy scripts
against a stand-in for the MiSTer (they refuse while another core runs), and the Quartus compilation of the skeleton with its timing report.
On the real MiSTer (2026-12-27): `make status`, `deploy`, `shot`, `keys`, `menu` and `make live` with the skeleton
(3 checks of the debug strip in screenshots passed; the square moved with the arrow keys). Sound was not listened to.
Not tested on the MiSTer: `make put`, loading a file through the OSD menu, boot.rom.
Not tested at all: the `.vscode/` setup inside VS Code, `db.json` with a real GitHub repository and the Downloader.

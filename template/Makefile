# Makefile: every daily action of a MiSTer core in one place. Shared by all cores (change it in mister-kit and
# run mister-sync); what is special about this core is in core.mk.   make help
include core.mk
# sim/gen.mk (optional): rules for sources generated for the simulator; it adds them to SIM_GEN
-include sim/gen.mk
# this computer (optional): BUILD_HOST = name of the computer that compiles with Quartus, see README
-include $(HOME)/.config/mister-kit/local.mk

J ?= $(shell nproc 2>/dev/null || sysctl -n hw.ncpu)
MAC := $(filter Darwin,$(shell uname -s))
# Apple clang on ARM has no -march=native
NATIVE = $(if $(MAC),-mcpu=native,-march=native)
# mister-kit itself (KIT = folder in local.mk when it is somewhere else)
KIT ?= $(HOME)/dev/mister-kit
CODE := $(shell command -v code 2>/dev/null || ls '/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code' 2>/dev/null)
DEBUGGER = $(if $(shell command -v gdb 2>/dev/null),gdb --args,lldb --)
MS ?= 200
# what a core with a test bench of its own may set in core.mk
SIM_TB ?= sim/tb.cpp
TEST_CMD ?= python3 -m pytest -q sim $(if $(T),-k $(T))
# FILE=path: a file to load at the start, as from the menu of the MiSTer (FILE=game.tap, FILE=disk.img@2 for index 2)
RUN_CMD ?= $(SIM) --window $(if $(FILE),--keys "load:$(FILE)") $(ARGS)
# empty in core.mk: the core records no waveforms (make wave says so and builds nothing)
WAVE_CMD ?= $(SIMT) --fst sim/out/wave.fst --png sim/out/wave.png --ms $(MS) $(ARGS)
# what "make check" runs after building the simulator: something short that proves the core works on this computer
CHECK_CMD ?= $(TEST_CMD)
# the lines of "make help" for the commands above
TEST_HELP ?= make test [T=name]    run the simulator tests (pytest; pictures in sim/out/)
RUN_HELP ?= make run [FILE=...] [ARGS=...]   the core in a window, keys from this keyboard (F12 saves window.png)
WAVE_HELP ?= make wave [MS=200] [ARGS=...]   record waveforms to sim/out/wave.fst and open the viewer (in VS Code: VaporView)
SIM_RTL = $(filter-out $(SIM_EXCLUDE), $(sort $(wildcard rtl/*.sv rtl/*.v sim/gen/*.v sim/*.sv sim/*.v) $(SIM_EXTRA) $(SIM_GEN)))
SDL := $(shell pkg-config --exists sdl2 2>/dev/null && echo 1)
VROOT := $(shell verilator --getenv VERILATOR_ROOT 2>/dev/null)
CXX_SIM = -std=c++20 -I$(CURDIR)/sim/lib -DCLK_HZ=$(CLK_HZ) $(if $(SDL),-DWITH_SDL $(shell pkg-config --cflags sdl2))
LD_SIM = -lz $(if $(SDL),$(shell pkg-config --libs sdl2))
VFLAGS = --cc --exe --build -j $(J) --x-assign fast --x-initial fast -Wno-fatal -Wno-lint -Wno-style --top-module $(TOP) $(SIM_VFLAGS)
SIM_DEPS = $(SIM_RTL) $(wildcard sim/*.cpp sim/*.h sim/lib/*.h rtl/*.hex rtl/*.mem) $(SIM_DEPS_EXTRA) core.mk Makefile
# strict, but without the warnings that ordinary FPGA style always gives; LINT_EXTRA in core.mk adds or removes some
LINT_FLAGS = -Wall -Wno-DECLFILENAME -Wno-PINCONNECTEMPTY -Wno-PROCASSINIT -Wno-WIDTHEXPAND -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM $(LINT_EXTRA)
SIM = sim/obj_dir/sim
SIMT = sim/obj_trace/sim
export NAME TOP CLK_HZ GITHUB MENU_DIR MISTER QUARTUS_IMAGE BUILD_HOST RELEASE_REPO DB_SCRIPTS K

help:
	@$(if $(CORE_HELP),echo "$(NAME): $(CORE_HELP)",true)
	@echo "$(NAME) - MiSTer core. On this computer:"
	@echo "  make sim              build the simulator ($(SIM))"
	@echo "  $(TEST_HELP)"
	@echo "  $(RUN_HELP)"
	@$(if $(WAVE_CMD),echo "  $(WAVE_HELP)",true)
	@echo "  make check            build the simulator and run the short tests: does the core work on this computer?"
	@echo "  make debug [ARGS=...] the simulator under gdb or lldb (build with symbols)"
	@echo "  make lint             strict Verilator check of the machine"
	@echo "  make build [DATE=YYYYMMDD]      Quartus in docker$(if $(BUILD_HOST), on $(BUILD_HOST),) -> build/$(NAME)_DATE.rbf, then the timing report"
	@echo "  make timing           the timing and size report of the last build again"
	@echo "On the MiSTer ($(MISTER); refused when another core runs there or another session has claimed it, FORCE=1 overrides):"
	@echo "  make status           which core runs now and who has claimed the MiSTer"
	@echo "  make deploy [RBF=...] copy the newest build and start it"
	@echo "  make shot [N=name]    screenshot -> build/live/name.png (and the debug strip, if it is there)"
	@echo "  make keys K='text{enter}'       type on the MiSTer"
	@echo "  make put F='files'    copy files to games/$(NAME)"
	@echo "  make live             the live test of this core (tools/live_test.sh)"
	@echo "  make menu             back to the MiSTer menu and give up the claim (frees the MiSTer for others)"
	@echo "Release:"
	@echo "  make release [RBF=...]          copy a build to releases/ (never over an old one) and make db.json"
	@echo "mister-kit ($(KIT)):"
	@echo "  make sync             show the shared files that differ from mister-kit (make sync-apply updates them)"
	@echo "  make doctor           check the tools on this computer"
	@echo "  make clean            remove simulator builds and pictures$(if $(CLEAN_EXTRA), ($(CLEAN_EXTRA) too),)"

sim: $(SIM)
$(SIM): $(SIM_DEPS)
	verilator $(VFLAGS) -O3 -CFLAGS "-O3 $(NATIVE) $(CXX_SIM)" -LDFLAGS "$(LD_SIM)" -Mdir sim/obj_dir -o sim $(SIM_RTL) $(CURDIR)/$(SIM_TB)
	@$(MAKE) -s compile_commands.json
# with waveforms and symbols for gdb (about half the speed)
$(SIMT): $(SIM_DEPS)
	verilator $(VFLAGS) -O3 --trace-fst $(TRACE_VFLAGS) -CFLAGS "-O1 -g $(CXX_SIM)" -LDFLAGS "$(LD_SIM)" -Mdir sim/obj_trace -o sim $(SIM_RTL) $(CURDIR)/$(SIM_TB)

# for clangd, CLion and VS Code: how the test bench is compiled
compile_commands.json: core.mk Makefile
	@printf '[{"directory": "%s", "file": "$(SIM_TB)", "command": "g++ %s -Isim/obj_dir -I%s/include -I%s/include/vltstd -c $(SIM_TB)"}]\n' "$(CURDIR)" "$(subst ",\",$(CXX_SIM))" "$(VROOT)" "$(VROOT)" > $@

test: $(SIM)
	$(TEST_CMD)

run: $(SIM)
	$(RUN_CMD)

ifeq ($(strip $(WAVE_CMD)),)
wave:
	@echo "$(NAME) records no waveforms (WAVE_CMD is empty in core.mk)."; false
else
wave: $(SIMT)
	@mkdir -p sim/out
	$(WAVE_CMD)
	@if [ "$$TERM_PROGRAM" = vscode ] && [ -n "$(CODE)" ]; then "$(CODE)" sim/out/wave.fst; \
	elif command -v surfer >/dev/null; then surfer sim/out/wave.fst & \
	elif command -v gtkwave >/dev/null; then gtkwave sim/out/wave.fst $(wildcard sim/wave.gtkw) >/dev/null 2>&1 & \
	else echo "sim/out/wave.fst is ready; no viewer found (install gtkwave or surfer)"; fi
endif

# the answer to "does this core work on this computer": the tools, the simulator, the short tests
check:
	@$(KIT)/bin/mister-doctor >/dev/null || { $(KIT)/bin/mister-doctor | grep MISSING; exit 1; }
	@$(MAKE) --no-print-directory sim
	$(CHECK_CMD)
	@echo "$(NAME) works on this computer ($$(uname -sm))."

debug: $(SIMT)
	$(DEBUGGER) $(SIMT) $(ARGS)

# sim/lint.vlt (optional): warnings the core accepts, by file and rule (lint_off -rule WIDTHTRUNC -file "rtl/x.sv")
lint:
	verilator --lint-only $(LINT_FLAGS) --top-module $(TOP) $(SIM_VFLAGS) $(wildcard sim/lint.vlt) $(SIM_RTL)

build:
	tools/compile.sh $(DATE)
timing:
	tools/report.sh

status deploy menu:
	tools/mister.sh $@ $(RBF)
shot:
	tools/mister.sh shot $(N)
keys:
	@tools/mister.sh keys
put:
	tools/mister.sh put $(F)
live:
	tools/live_test.sh $(RBF)

release:
	tools/release.sh $(RBF)

# the shared files of this core against mister-kit: what differs, and bring them up to date
sync:
	$(KIT)/bin/mister-sync .
sync-apply:
	$(KIT)/bin/mister-sync --apply .
doctor:
	$(KIT)/bin/mister-doctor

clean:
	rm -rf sim/obj_* sim/out compile_commands.json .pytest_cache sim/__pycache__ sim/lib/__pycache__ tools/__pycache__ $(CLEAN_EXTRA)

.PHONY: help sim test run wave debug lint build timing status deploy menu shot keys put live release sync sync-apply doctor check clean

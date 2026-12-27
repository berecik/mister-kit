# core.mk: what is special about this core. Read by the Makefile and by the scripts in tools/.
# One value per line, no quotes, no comments after a value.

# the core name: first word of CONF_STR, name of the .qpf/.qsf, of games/NAME and of NAME_YYYYMMDD.rbf
NAME = MyCore
# the module the simulator runs
TOP = mycore
# clock of that module in Hz
CLK_HZ = 40000000
# GitHub repository (for db.json of the MiSTer Downloader)
GITHUB = berecik/MyCore_MiSTer
# folder of the core on the MiSTer card
MENU_DIR = _Computer
# ssh name of the MiSTer
MISTER = mister
# Quartus in docker
QUARTUS_IMAGE = theypsilon/quartus-lite-c5:17.0.2

# Simulator sources: by default every .sv/.v in rtl/, sim/ and sim/gen/, except these
SIM_EXCLUDE = rtl/pll.v
# extra Verilator options (-GPARAM=value, --public-flat-rw, ...)
SIM_VFLAGS =
# more sources outside rtl/*.sv, rtl/*.v, sim/*.sv and sim/gen/*.v (rtl/tape/tape.sv ...)
SIM_EXTRA =
# extra options of "make lint" (-Wno-WIDTHTRUNC, -Wwarn-UNUSEDSIGNAL, ...)
LINT_EXTRA =

# Optional, for a core with a test bench or a release repository of its own (leave out for the defaults):
#   CORE_HELP = ...                a line shown first by "make help": what is different in this core
#   SIM_TB = sim/tb.cpp            the C++ test bench
#   SIM_DEPS_EXTRA =               more files the simulator depends on
#   TRACE_VFLAGS =                 extra Verilator options of the build with waveforms
#   TEST_CMD = ...                 what "make test" runs (default: pytest in sim/); may use $(T) and $(ARGS)
#   RUN_CMD = ...                  what "make run" runs (default: the simulator with --window); may use $(FILE), $(ARGS)
#   WAVE_CMD = ...                 what "make wave" runs before the viewer opens sim/out/wave.fst; empty = no waveforms
#   CHECK_CMD = ...                what "make check" runs after building the simulator (default: TEST_CMD)
#   TEST_HELP = / RUN_HELP = / WAVE_HELP =    the lines of "make help" for these commands
#   CLEAN_EXTRA = sim/results      more for "make clean" to remove
#   RELEASE_REPO = ../Name_MiSTer  folder of the public repository that gets releases/ and db.json
#   DB_SCRIPTS = a.sh b.sh         scripts listed in db.json for the Scripts menu (default: get_*.sh)

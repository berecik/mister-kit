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
# extra options of "make lint" (-Wno-WIDTHTRUNC, -Wwarn-UNUSEDSIGNAL, ...)
LINT_EXTRA =

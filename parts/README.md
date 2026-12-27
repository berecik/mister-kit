# Parts

Building blocks proven in the earlier cores. `mister-new NAME --with t80,sdram` copies them into the new core;
later, copy by hand.

## T80 (Z80 CPU, VHDL)
From the CA80 core (the same files run the Z88 and the Elwro 800). Licence: BSD-style, see the file headers.

- Use the entity `T80pa` with one clock and two clock enables: `.CLK(clk), .CEN_p(...), .CEN_n(...)`, half a CPU
  clock apart (CA80: a counter 0..9 at 40 MHz, `CEN_p` at 9 and `CEN_n` at 4 = 4 MHz).
- Quartus reads the VHDL (lines in `files.qip`). Verilator reads no VHDL: `sim/gen.mk` converts it with GHDL in
  docker to `sim/gen/t80pa.v` on the first `make sim`.
- Timing: the registers change only on the enables, so add to the `.sdc` (see the example in it):
  `set_multicycle_path -from {emu|<core>|cpu|*} -to {emu|<core>|cpu|*} -setup 2` and `-hold 1`.
- During the first opcode fetch after reset `IORQ_n` is low together with `MREQ_n`: logic that takes
  "IORQ and M1" for interrupt acknowledge must also want `MREQ_n` high.

## sdram (SDRAM controller + simulator model)
From the Z88 core, proven on a 128 MB MiSTer SDRAM module.

- `rtl/sdram.sv`: single byte reads and writes in a fixed pattern of 6 clocks, written for a clock near 40 MHz.
  The byte masks also go out on A12/A11, where the MiSTer SDRAM boards take DQMH/DQML from. Read the header
  before changing the clock: the read capture point was found on the real board.
- `sim/sdram_model.sv`: a chip model that shows the data late and removes it early, checks the order of the
  commands and counts errors; it also has a stand-in for `altddio_out`. To use it, write a small simulator top
  that joins your machine, `sdram` and `sdram_model` (see `z88_sdram` in `~/dev/z88-mister/sim/sdram_model.sv`)
  and set `TOP` in `core.mk` to it.
- In `emu` remove the `assign {SDRAM_...} = 'Z;` line and connect the controller.

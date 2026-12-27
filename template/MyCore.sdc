derive_pll_clocks
derive_clock_uncertainty

# core specific constraints
# Example for a CPU whose registers change only on a clock enable every N clocks (T80 with CEN):
#   set_multicycle_path -from {emu|mycore|cpu|*} -to {emu|mycore|cpu|*} -setup 2
#   set_multicycle_path -from {emu|mycore|cpu|*} -to {emu|mycore|cpu|*} -hold 1

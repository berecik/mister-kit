#!/bin/sh
# vhdl2v.sh TOP OUT.v FILE.vhd...: converts VHDL (in order of dependence) to Verilog with GHDL in docker, for
# Verilator, which reads no VHDL. Quartus keeps using the VHDL files. Put the result in sim/gen/ (not in git):
#   tools/vhdl2v.sh T80pa sim/gen/t80pa.v rtl/T80/T80_Pack.vhd rtl/T80/T80_ALU.vhd rtl/T80/T80_MCode.vhd \
#       rtl/T80/T80_Reg.vhd rtl/T80/T80.vhd rtl/T80/T80pa.vhd
# GHDL_SYNTH in the environment: more options of "ghdl synth", such as -gNAME=value for a generic.
# Shared by all cores (change it in mister-kit and run mister-sync).
. "$(dirname "$0")/common.sh"
[ $# -ge 3 ] || { sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
TOP="$1"; OUT="$2"; shift 2
mkdir -p "$(dirname "$P/$OUT")"
docker run --rm --platform linux/amd64 -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$P":/w -w /w hdlc/ghdl sh -c \
	"mkdir -p /tmp/g && ghdl -a --workdir=/tmp/g --std=08 -fsynopsys $* && ghdl synth --workdir=/tmp/g --latches --std=08 -fsynopsys --out=verilog $GHDL_SYNTH $TOP" \
	> "$P/$OUT.new" 2> "$P/$OUT.log" && mv "$P/$OUT.new" "$P/$OUT" && echo "$OUT ($(wc -l < "$P/$OUT" | tr -d ' ') lines)" || { rm -f "$P/$OUT.new"; echo "GHDL failed, see $OUT.log"; tail -5 "$P/$OUT.log"; exit 1; }

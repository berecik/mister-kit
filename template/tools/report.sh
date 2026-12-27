#!/bin/sh
# report.sh: timing and size of the last compilation, from build/reports/. Exit code 3 when timing is not met.
# Shared by all cores (change it in mister-kit and run mister-sync).
. "$(dirname "$0")/common.sh"
R="$P/build/reports"
[ -f "$R/$NAME.sta.summary" ] || { echo "No report in build/reports: compile first (make build)"; exit 1; }
grep -E "Logic utilization|Total registers|block memory bits|Total RAM Blocks|Total DSP" "$R/$NAME.fit.summary" | sed 's/^/  /'
# the worst slack of every kind of check; the clocks of the core itself are the ones with "emu|"
awk -v core="emu|" '
	/^Type/  { kind = $0; sub(/^Type *: */, "", kind); sub(/ *\047.*/, "", kind); clock = $0; sub(/^[^\047]*\047/, "", clock); sub(/\047.*/, "", clock) }
	/^Slack/ { s = $3 + 0
		if (!(kind in worst) || s < worst[kind]) { worst[kind] = s; where[kind] = clock }
		if (index(clock, core) && (!(kind in cw) || s < cw[kind])) cw[kind] = s
		if (s < 0) { bad = 1; printf "  NEGATIVE %s slack %.3f ns: %s\n", kind, s, clock } }
	END {
		for (k in worst) printf "  worst %-26s %7.3f ns  (%s)%s\n", k " slack", worst[k], where[k], (k in cw) ? sprintf("; core clock %.3f ns", cw[k]) : ""
		if (bad) { print "TIMING IS NOT MET"; exit 3 }
		print "Timing is met."
	}' "$R/$NAME.sta.summary"
W=$?
N=$(grep -a -c "^Critical Warning" "$P/build/compile.log" 2>/dev/null); [ "${N:-0}" != 0 ] && echo "  $N critical warnings in build/compile.log (grep -a '^Critical Warning' build/compile.log)"
exit $W

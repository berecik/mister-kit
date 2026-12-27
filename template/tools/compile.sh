#!/bin/sh
# compile.sh [YYYYMMDD]: compiles a copy of the project with Quartus in docker -> build/NAME_YYYYMMDD.rbf
# (default: today), then prints the timing and size report. Exit code: 0 = fine, 3 = compiled but timing
# is not met, other = compilation failed. The log is build/compile.log, the reports are in build/reports/.
# Shared by all cores (change it in mister-kit and run mister-sync).
. "$(dirname "$0")/common.sh"
B="$HOME/.cache/$LOWER-build"; mkdir -p "$P/build/reports" "$B"
# one compilation at a time: two in the same folder spoil each other's .qsf
N="$LOWER-compile"; [ -n "$(docker ps -q -f name=^$N\$)" ] && { echo "A compilation is already running (docker stop $N to stop it)"; exit 2; }
trap 'docker stop -t 3 $N >/dev/null 2>&1' INT TERM
rsync -a --delete --exclude db --exclude incremental_db --exclude output_files --exclude build_id.v "$P/sys" "$P/rtl" "$P/$NAME".q?f "$P/$NAME".s* "$P/files.qip" "$B/" || exit 1
START=$(date +%s)
docker run --rm --name "$N" -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$B":/w -w /w "$QUARTUS_IMAGE" quartus_sh --flow compile "$NAME" > "$P/build/compile.log" 2>&1; W=$?
rm -f "$P"/build/reports/*
cp "$B"/output_files/*.summary "$B"/output_files/*.sta.rpt "$B"/output_files/*.fit.rpt "$B"/output_files/*.map.rpt "$P/build/reports/" 2>/dev/null
if [ $W != 0 ]; then
	echo "Compilation FAILED after $(( $(date +%s) - START )) s. Errors (all of the log: build/compile.log):"
	grep -a -E "^Error" "$P/build/compile.log" | head -20
	exit $W
fi
OUT="$P/build/${NAME}_${1:-$(date +%Y%m%d)}.rbf"
cp "$B/output_files/$NAME.rbf" "$OUT" || exit 1
echo "Compiled in $(( $(date +%s) - START )) s: $OUT ($(stat -c %s "$OUT") bytes)"
exec "$P/tools/report.sh"

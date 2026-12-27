#!/bin/sh
# compile.sh [YYYYMMDD]: compiles a copy of the project with Quartus in docker -> build/NAME_YYYYMMDD.rbf
# (default: today), then prints the timing and size report. Exit code: 0 = fine, 3 = compiled but timing
# is not met, other = compilation failed. The log is build/compile.log, the reports are in build/reports/.
# With BUILD_HOST set (in ~/.config/mister-kit/local.mk or the environment) the copy is compiled on that
# computer over ssh and the result is fetched back: for computers that cannot run Quartus (a Mac, an ARM board).
# Shared by all cores (change it in mister-kit and run mister-sync).
. "$(dirname "$0")/common.sh"
# a released file is never replaced, so a date that is already released is refused before the long compilation
D="${1:-$(date +%Y%m%d)}"
# without the release repository on this computer the check cannot be made: then the date must be given
[ -d "$REL" ] || [ -n "$1" ] || { echo "The release repository $REL is not on this computer, so nobody can tell whether ${NAME}_$D.rbf is already released: clone it there, or name the date yourself (make build DATE=YYYYMMDD)"; exit 1; }
[ -e "$REL/releases/${NAME}_$D.rbf" ] && { echo "${NAME}_$D.rbf is already released: build with a new date (make build DATE=YYYYMMDD)"; exit 1; }
B="$HOME/.cache/$LOWER-build"; mkdir -p "$P/build/reports" "$B"
N="$LOWER-compile"
SRC="--exclude db --exclude incremental_db --exclude output_files --exclude build_id.v"
if [ -n "$BUILD_HOST" ]; then
	RB=".cache/$LOWER-build"                          # on the build host, under its home folder
	on() { ssh -o BatchMode=yes -o LogLevel=ERROR "$BUILD_HOST" "$@"; }
	WHERE=" on $BUILD_HOST"
	on "mkdir -p $RB && docker image inspect $QUARTUS_IMAGE >/dev/null" || { echo "$BUILD_HOST does not answer over ssh or has no docker image $QUARTUS_IMAGE"; exit 1; }
else
	case "$(uname -m)" in x86_64|amd64) ;; *) echo "Quartus needs an x86-64 computer and this is $(uname -m): put BUILD_HOST = name of such a computer in ~/.config/mister-kit/local.mk"; exit 1;; esac
	on() { sh -c "$*"; }
	WHERE=""
fi
# one compilation at a time: two in the same folder spoil each other's .qsf
[ -n "$(on "docker ps -q -f name=^$N\\\$")" ] && { echo "A compilation is already running$WHERE (docker stop $N to stop it)"; exit 2; }
trap 'on "docker stop -t 3 $N" >/dev/null 2>&1' INT TERM
START=$(date +%s)
if [ -n "$BUILD_HOST" ]; then
	rsync -a -e "ssh -o LogLevel=ERROR" --delete $SRC "$P/sys" "$P/rtl" "$P/$NAME".q?f "$P/$NAME".s* "$P/files.qip" "$BUILD_HOST:$RB/" || exit 1
	on "docker run --rm --name $N -u \$(id -u):\$(id -g) -e HOME=/tmp -v \$HOME/$RB:/w -w /w $QUARTUS_IMAGE quartus_sh --flow compile $NAME" > "$P/build/compile.log" 2>&1; W=$?
	rm -rf "$B/output_files"; rsync -a -e "ssh -o LogLevel=ERROR" "$BUILD_HOST:$RB/output_files" "$B/" 2>/dev/null
else
	rsync -a --delete $SRC "$P/sys" "$P/rtl" "$P/$NAME".q?f "$P/$NAME".s* "$P/files.qip" "$B/" || exit 1
	docker run --rm --name "$N" -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$B":/w -w /w "$QUARTUS_IMAGE" quartus_sh --flow compile "$NAME" > "$P/build/compile.log" 2>&1; W=$?
fi
rm -f "$P"/build/reports/*
cp "$B"/output_files/*.summary "$B"/output_files/*.sta.rpt "$B"/output_files/*.fit.rpt "$B"/output_files/*.map.rpt "$P/build/reports/" 2>/dev/null
if [ $W != 0 ]; then
	echo "Compilation$WHERE FAILED after $(( $(date +%s) - START )) s. Errors (all of the log: build/compile.log):"
	grep -a -E "^Error" "$P/build/compile.log" | head -20
	exit $W
fi
OUT="$P/build/${NAME}_$D.rbf"
cp "$B/output_files/$NAME.rbf" "$OUT" || exit 1
echo "Compiled$WHERE in $(( $(date +%s) - START )) s: $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
exec "$P/tools/report.sh"

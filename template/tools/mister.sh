#!/bin/sh
# mister.sh: work with the real MiSTer over ssh. Shared by all cores (change it in mister-kit and run mister-sync).
#   mister.sh status            which core runs now
#   mister.sh free              exit code 0 when this session may use the MiSTer (menu or this core), else 2
#   mister.sh deploy [RBF]      copy a build (default: the newest in build/) to the card and start it
#   mister.sh menu              back to the MiSTer menu
#   mister.sh shot [NAME]       screenshot -> build/live/NAME.png, and the debug strip if the picture has one
#   mister.sh keys 'TEXT'       type on the MiSTer (see tools/mister_keys.py: {f12} {enter} {wait} {alt+b} ...)
#   mister.sh put FILE...       copy files to games/NAME
#   mister.sh ssh COMMAND       run a command on the MiSTer
# The MiSTer is shared: deploy, menu, keys and put refuse to work unless the MiSTer shows its menu or this very
# core. FORCE=1 overrides that; use it only when the user said the MiSTer is yours.
# Screenshots do not show the OSD menu. The card is slow (about 7 MB/s).
. "$(dirname "$0")/common.sh"
M="ssh -o ConnectTimeout=8 -o BatchMode=yes $MISTER"
CARD=/media/fat
current() { $M cat /tmp/CORENAME 2>/dev/null; }
guard() {
	C="$(current)" || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	[ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	[ "$C" = MENU ] || [ "$C" = "$NAME" ] || [ -n "$FORCE" ] || { echo "The MiSTer runs $C: somebody else is using it. Stopped (FORCE=1 overrides)."; exit 2; }
}
wait_core() { # expected name, seconds
	i=0; while [ $i -lt "$2" ]; do sleep 1; [ "$(current)" = "$1" ] && return 0; i=$((i + 1)); done; return 1
}
CMD="$1"; [ $# -gt 0 ] && shift
case "$CMD" in
status)
	C="$(current)"; [ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	case "$C" in MENU) echo "MENU: the MiSTer is free";; "$NAME") echo "$C: this core is running";; *) echo "$C: another core is running";; esac;;
free)
	guard;;
deploy)
	RBF="${1:-$(ls -t "$P"/build/"$NAME"_*.rbf 2>/dev/null | head -1)}"
	[ -f "$RBF" ] || { echo "No build to deploy: make build"; exit 1; }
	guard
	F="$(basename "$RBF")"
	$M "mkdir -p $CARD/games/$NAME $CARD/screenshots/$NAME" 2>/dev/null
	scp -q -o BatchMode=yes "$RBF" "$MISTER:$CARD/$MENU_DIR/$F" 2>/dev/null || { echo "Cannot copy $F to the MiSTer"; exit 1; }
	[ "$($M md5sum "$CARD/$MENU_DIR/$F" 2>/dev/null | cut -d' ' -f1)" = "$(md5sum "$RBF" | cut -d' ' -f1)" ] || { echo "$F on the card differs from the build"; exit 1; }
	$M "echo 'load_core $CARD/$MENU_DIR/$F' > /dev/MiSTer_cmd" 2>/dev/null
	if wait_core "$NAME" 15; then echo "$F is running on the MiSTer"; else echo "$F was loaded but the MiSTer says: $(current) (is the first word of CONF_STR $NAME?)"; exit 1; fi;;
menu)
	guard
	$M "echo 'load_core $CARD/menu.rbf' > /dev/MiSTer_cmd" 2>/dev/null
	if wait_core MENU 15; then echo "The MiSTer is back in its menu"; else echo "The MiSTer says: $(current)"; exit 1; fi;;
shot)
	C="$(current)"; [ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	OUT="$P/build/live"; mkdir -p "$OUT"; N="${1:-shot-$(date +%H%M%S)}"
	S="$($M "echo screenshot > /dev/MiSTer_cmd; sleep 2; ls -t $CARD/screenshots/$C 2>/dev/null | head -1" 2>/dev/null)"
	[ -n "$S" ] || { echo "No screenshot in screenshots/$C"; exit 1; }
	scp -q -o BatchMode=yes "$MISTER:$CARD/screenshots/$C/$S" "$OUT/$N.png" 2>/dev/null || { echo "Cannot fetch the screenshot"; exit 1; }
	echo "$OUT/$N.png"
	python3 "$P/tools/strip.py" "$OUT/$N.png" 2>/dev/null || true;;
keys)
	guard
	scp -q -o BatchMode=yes "$P/tools/mister_keys.py" "$MISTER:/tmp/mister_keys.py" 2>/dev/null || exit 1
	$M "python3 /tmp/mister_keys.py '$1'" 2>/dev/null;;
put)
	guard
	[ $# -gt 0 ] || { echo "usage: mister.sh put FILE..."; exit 1; }
	$M "mkdir -p $CARD/games/$NAME" 2>/dev/null
	scp -q -o BatchMode=yes "$@" "$MISTER:$CARD/games/$NAME/" 2>/dev/null && echo "Copied to games/$NAME: $*";;
ssh)
	$M "$@" 2>/dev/null;;
*)
	sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 1;;
esac

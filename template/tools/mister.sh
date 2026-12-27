#!/bin/sh
# mister.sh: work with the real MiSTer over ssh. Shared by all cores (change it in mister-kit and run mister-sync).
#   mister.sh status            which core runs now, and who has claimed the MiSTer
#   mister.sh free              claims the MiSTer for this core; exit code 0 when it is ours, else 2
#   mister.sh deploy [RBF]      copy a build (default: the newest in build/) to the card and start it
#   mister.sh menu              back to the MiSTer menu, and give up the claim
#   mister.sh shot [NAME]       screenshot -> build/live/NAME.png, and the debug strip if the picture has one
#   mister.sh keys ['TEXT']     type on the MiSTer; without TEXT the text is taken from $K (see tools/mister_keys.py: {f12} {enter} {wait} {alt+b} ...)
#   mister.sh put FILE...       copy files to games/NAME
#   mister.sh ssh COMMAND       run a command on the MiSTer
# The MiSTer is shared: deploy, menu, keys and put refuse to work unless the MiSTer shows its menu or this very
# core, and shot unless this very core runs. Sessions that use mister-kit also claim the MiSTer: the first of
# these commands makes /tmp/mister-kit.lock there (core@computer and the time), "menu" removes it, and a claim
# of another session younger than 4 hours stops the commands. Cores with scripts of their own know nothing of
# the claim; the name of the running core protects against those. FORCE=1 overrides both; use it only when the
# user said the MiSTer is yours.
# Screenshots do not show the OSD menu. The card is slow (about 7 MB/s).
. "$(dirname "$0")/common.sh"
M="ssh -o ConnectTimeout=8 -o BatchMode=yes -o LogLevel=ERROR $MISTER"
SCP="scp -q -o BatchMode=yes -o LogLevel=ERROR"
LOCK=/tmp/mister-kit.lock
ME="$NAME@$(hostname | cut -d. -f1)"
CARD=/media/fat
current() { $M cat /tmp/CORENAME 2>/dev/null; }
# the running core, then the claim: "CORE|owner|age in seconds" (owner empty when nobody has claimed)
state() { $M "printf '%s|%s|' \"\$(cat /tmp/CORENAME)\" \"\$(cat $LOCK/owner 2>/dev/null)\"; echo \$(( \$(date +%s) - \$(cat $LOCK/time 2>/dev/null || echo 0) ))" 2>/dev/null; }
guard() {
	S="$(state)"; C="${S%%|*}"; O="${S#*|}"; A="${O#*|}"; O="${O%%|*}"
	[ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	[ -n "$FORCE" ] && { $M "mkdir -p $LOCK; echo '$ME' > $LOCK/owner; date +%s > $LOCK/time" 2>/dev/null; return 0; }
	[ "$C" = MENU ] || [ "$C" = "$NAME" ] || { echo "The MiSTer runs $C: somebody else is using it. Stopped (FORCE=1 overrides)."; exit 2; }
	if [ -n "$O" ] && [ "$O" != "$ME" ] && [ "${A:-99999}" -lt 14400 ]; then
		echo "The MiSTer is claimed by $O ($((A / 60)) minutes ago). Stopped (FORCE=1 overrides)."; exit 2
	fi
	# ours already: refresh the time. Otherwise take it: mkdir succeeds for one session only
	if [ "$O" = "$ME" ]; then $M "date +%s > $LOCK/time" 2>/dev/null
	else
		[ -n "$O" ] && $M "rm -rf $LOCK" 2>/dev/null          # an old claim
		$M "mkdir $LOCK 2>/dev/null && echo '$ME' > $LOCK/owner && date +%s > $LOCK/time" 2>/dev/null \
			|| { echo "Another session claimed the MiSTer just now: $($M "cat $LOCK/owner" 2>/dev/null). Stopped."; exit 2; }
	fi
}
wait_core() { # expected name, seconds
	i=0; while [ $i -lt "$2" ]; do sleep 1; [ "$(current)" = "$1" ] && return 0; i=$((i + 1)); done; return 1
}
CMD="$1"; [ $# -gt 0 ] && shift
case "$CMD" in
status)
	S="$(state)"; C="${S%%|*}"; O="${S#*|}"; A="${O#*|}"; O="${O%%|*}"
	[ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	case "$C" in MENU) T="MENU: no core is running";; "$NAME") T="$C: this core is running";; *) T="$C: another core is running";; esac
	if [ -z "$O" ] || [ "${A:-99999}" -ge 14400 ]; then echo "$T; nobody has claimed the MiSTer"
	elif [ "$O" = "$ME" ]; then echo "$T; claimed by this session ($O)"
	else echo "$T; claimed by $O $((A / 60)) minutes ago"; fi;;
free)
	guard;;
deploy)
	RBF="${1:-$(ls -t "$P"/build/"$NAME"_*.rbf 2>/dev/null | head -1)}"
	[ -f "$RBF" ] || { echo "No build to deploy: make build"; exit 1; }
	guard
	F="$(basename "$RBF")"
	$M "mkdir -p $CARD/games/$NAME $CARD/screenshots/$NAME" 2>/dev/null
	$SCP "$RBF" "$MISTER:$CARD/$MENU_DIR/$F" 2>/dev/null || { echo "Cannot copy $F to the MiSTer"; exit 1; }
	[ "$($M md5sum "$CARD/$MENU_DIR/$F" 2>/dev/null | cut -d' ' -f1)" = "$(md5of "$RBF")" ] || { echo "$F on the card differs from the build"; exit 1; }
	$M "echo 'load_core $CARD/$MENU_DIR/$F' > /dev/MiSTer_cmd" 2>/dev/null
	if wait_core "$NAME" 15; then echo "$F is running on the MiSTer"; else echo "$F was loaded but the MiSTer says: $(current) (is the first word of CONF_STR $NAME?)"; exit 1; fi;;
menu)
	guard
	$M "echo 'load_core $CARD/menu.rbf' > /dev/MiSTer_cmd" 2>/dev/null
	if wait_core MENU 15; then $M "rm -rf $LOCK" 2>/dev/null; echo "The MiSTer is back in its menu and free"; else echo "The MiSTer says: $(current)"; exit 1; fi;;
shot)
	C="$(current)"; [ -n "$C" ] || { echo "No answer from the MiSTer (ssh $MISTER)"; exit 1; }
	# a screenshot goes to screenshots/CORE on the card: only of this core, not into another session's folder
	[ "$C" = "$NAME" ] || [ -n "$FORCE" ] || { echo "The MiSTer runs $C, not $NAME: no screenshot taken (FORCE=1 overrides)."; exit 2; }
	OUT="$P/build/live"; mkdir -p "$OUT"; N="${1:-shot-$(date +%H%M%S)}"
	S="$($M "echo screenshot > /dev/MiSTer_cmd; sleep 2; ls -t $CARD/screenshots/$C 2>/dev/null | head -1" 2>/dev/null)"
	[ -n "$S" ] || { echo "No screenshot in screenshots/$C"; exit 1; }
	$SCP "$MISTER:$CARD/screenshots/$C/$S" "$OUT/$N.png" 2>/dev/null || { echo "Cannot fetch the screenshot"; exit 1; }
	echo "$OUT/$N.png"
	python3 "$P/tools/strip.py" "$OUT/$N.png" 2>/dev/null || true;;
keys)
	guard
	TEXT="${1-$K}"; [ -n "$TEXT" ] || { echo "usage: mister.sh keys 'TEXT'   (make keys K='text{enter}')"; exit 1; }
	$SCP "$P/tools/mister_keys.py" "$MISTER:/tmp/mister_keys.py" 2>/dev/null || { echo "Cannot copy the key script to the MiSTer"; exit 1; }
	# the text travels on standard input, so quotes and other signs in it need no care
	printf '%s' "$TEXT" | $M 'python3 /tmp/mister_keys.py "$(cat)"' 2>/dev/null;;
put)
	guard
	[ $# -gt 0 ] || { echo "usage: mister.sh put FILE..."; exit 1; }
	$M "mkdir -p $CARD/games/$NAME" 2>/dev/null
	if $SCP "$@" "$MISTER:$CARD/games/$NAME/" 2>/dev/null; then echo "Copied to games/$NAME: $*"; else echo "Cannot copy to games/$NAME: $*"; exit 1; fi;;
ssh)
	$M "$@" 2>/dev/null;;
*)
	sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1;;
esac

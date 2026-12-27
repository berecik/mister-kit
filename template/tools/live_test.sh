#!/bin/sh
# live_test.sh [RBF]: the test of MyCore on the real MiSTer. Starts the build, types, takes screenshots to
# build/live/ and checks the debug strip in them; puts the MiSTer back in its menu at the end.
# This file belongs to the core: extend it together with the core. Say in the README what it does not cover.
# After every change run it once on the real MiSTer and look at the pictures before committing: "ok" only means
# what check() compares.
P="$(cd "$(dirname "$0")/.." && pwd)"; cd "$P" || exit 1
M=tools/mister.sh; fail=0
check() { # name, wanted strip (10 hex digits, ? = any digit), picture
	GOT="$(python3 tools/strip.py --hex "build/live/$3.png" 2>/dev/null)"
	case "$GOT" in $2) echo "ok    $1";; *) echo "FAIL  $1: wanted $2, got ${GOT:-no strip}"; fail=1;; esac
}
$M free || exit $?
rm -f build/live/0*.png
$M ssh "rm -f /media/fat/config/MyCore.CFG"       # the settings of the menu: start from the defaults
$M deploy "$1" || exit $?
sleep 3
$M shot 01-start >/dev/null;  check "start: no key yet"            "000000000?" 01-start
$M keys 'a'
$M shot 02-key >/dev/null;    check "key A: code 1C, one key"      "1C01??????" 02-key
$M keys '{right}{right}{down}'
$M shot 03-arrows >/dev/null; check "arrows: code 72, four keys"   "7204??????" 03-arrows
$M menu
echo "Pictures: build/live/ - look at them too."
exit $fail

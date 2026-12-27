#!/bin/sh
# release.sh [RBF]: makes a build (default: the newest in build/) a release: copies it to releases/ and makes
# db.json for the MiSTer Downloader. A released file is never replaced: a new release needs a new date
# (make build DATE=YYYYMMDD). Committing and pushing is left to you.
# Shared by all cores (change it in mister-kit and run mister-sync).
. "$(dirname "$0")/common.sh"
RBF="${1:-$(ls -t "$P"/build/"$NAME"_*.rbf 2>/dev/null | head -1)}"
[ -f "$RBF" ] || { echo "No build to release: make build"; exit 1; }
[ -d "$REL" ] || { echo "The release repository $REL is not on this computer: clone it there first. Nothing released."; exit 1; }
F="$(basename "$RBF")"; mkdir -p "$REL/releases"
if [ -e "$REL/releases/$F" ]; then
	cmp -s "$RBF" "$REL/releases/$F" || { echo "releases/$F exists and differs: a released file is never replaced. Build with a new date."; exit 1; }
else
	"$P/tools/report.sh" >/dev/null 2>&1; [ $? = 3 ] && { echo "The last compilation does not meet timing: not released."; exit 3; }
	cp "$RBF" "$REL/releases/$F"
fi
REL="$REL" DB_SCRIPTS="$DB_SCRIPTS" python3 "$P/tools/make_db.py" && echo "Released: $REL/releases/$F. Now test it on the MiSTer, commit and push."

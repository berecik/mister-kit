# common.sh: read by the other scripts. Gives P (project folder) and the values of core.mk.
# Shared by all cores (change it in mister-kit and run mister-sync).
P="$(cd "$(dirname "$0")/.." && pwd)"
conf() { sed -n "s/^$1 *= *//p" "$P/core.mk" | head -1; }
: "${RELEASE_REPO:=$(conf RELEASE_REPO)}" "${DB_SCRIPTS:=$(conf DB_SCRIPTS)}"
# where releases/ and db.json live: this project, or the public repository of the core
case "$RELEASE_REPO" in "") REL="$P";; /*) REL="$RELEASE_REPO";; *) REL="$P/$RELEASE_REPO";; esac
: "${NAME:=$(conf NAME)}" "${GITHUB:=$(conf GITHUB)}" "${MENU_DIR:=$(conf MENU_DIR)}" "${MISTER:=$(conf MISTER)}" "${QUARTUS_IMAGE:=$(conf QUARTUS_IMAGE)}"
: "${MENU_DIR:=_Computer}" "${MISTER:=mister}" "${QUARTUS_IMAGE:=theypsilon/quartus-lite-c5:17.0.2}"
[ -n "$NAME" ] || { echo "NAME is not set in core.mk"; exit 1; }
LOWER="$(echo "$NAME" | tr A-Z a-z)"
# settings of this computer (BUILD_HOST), the same file the Makefile reads
[ -n "$BUILD_HOST" ] || BUILD_HOST="$(sed -n 's/^BUILD_HOST *= *//p' "$HOME/.config/mister-kit/local.mk" 2>/dev/null | head -1)"
md5of() { if command -v md5sum >/dev/null; then md5sum "$1" | cut -d' ' -f1; else md5 -q "$1"; fi; }

#!/bin/bash
# DMS Opener: opens a file from your Google Drive / OneDrive folder in a Mac app.
# Called with a link like:
#   dms-open://open?root=My%20Drive&rel=Projects%2Fbudget.xlsx&app=GridCraft
# Safety: only opens existing documents inside ~/Library/CloudStorage (or your home
# folder), never programs or scripts, and never paths that try to climb out with "..".
set -u
set -f # no wildcard expansion of file names
URL="${1:-}"
OPEN="${DMS_OPEN_CMD:-/usr/bin/open}"; OSA="${DMS_OSA_CMD:-/usr/bin/osascript}" # (overridable only for tests)
alert() { echo "DMS Opener: $1" >&2; "$OSA" -e "display alert \"DMS Opener\" message \"$1\"" >/dev/null 2>&1; exit 1; }

urldecode() { local s="${1//+/ }"; printf '%b' "${s//%/\\x}"; }
param() { local q="${URL#*\?}"; local IFS='&'; for kv in $q; do [ "${kv%%=*}" = "$1" ] && { urldecode "${kv#*=}"; return; }; done; }

ROOT="$(param root)"; REL="$(param rel)"; FULL="$(param full)"; APP="$(param app)"
case "$REL" in */../*|../*|*/..|..) alert "Blocked: the path is not allowed.";; esac
case "$ROOT" in */*|..|.) alert "Blocked: the folder name is not allowed.";; esac

# Find the file: the full path DMS knows (Settings -> Folder location), else look for the
# connected folder by its name in the cloud folders on this Mac.
FILE=""
if [ -n "$FULL" ] && [ -f "$FULL" ]; then FILE="$FULL"; fi
if [ -z "$FILE" ]; then
  set +f # wildcards needed here: Google Drive's folder is named GoogleDrive-<your email>
  for base in "$HOME/Library/CloudStorage"/*/"$ROOT" "$HOME/Library/CloudStorage/$ROOT" "$HOME/$ROOT"; do
    if [ -n "$ROOT" ] && [ -f "$base/$REL" ]; then FILE="$base/$REL"; break; fi
  done
  set -f
fi
[ -n "$FILE" ] || alert "Couldn't find this file on your Mac: $ROOT/$REL. Tip: set the folder location in DMS Settings."

# Must really be inside the cloud folders or your home folder (no tricks with links).
[ -L "$FILE" ] && alert "Blocked: the file is a link."
REAL="$(cd "$(dirname "$FILE")" 2>/dev/null && pwd -P)/$(basename "$FILE")"
case "$REAL" in "$HOME"/*) ;; *) alert "Blocked: the file is outside your home folder.";; esac

# Documents only: never open programs or scripts.
EXT="$(printf '%s' "${REAL##*.}" | tr '[:upper:]' '[:lower:]')"
case "$EXT" in
  xlsx|xlsm|xls|csv|tsv|ods|numbers|docx|doc|odt|rtf|pages|txt|md|pptx|ppt|odp|key|pdf|jpg|jpeg|png|gif|heic|heif|tif|tiff|webp|svg|psd|mp4|mov|m4v|mp3|wav|m4a|stl|obj|3mf|ply|step|stp|iges|igs|f3d|dxf|dwg|gcode|blend|fbx|skp|epub|zip) ;;
  *) alert "Blocked: .$EXT files are not opened by DMS Opener.";;
esac

if [ -n "$APP" ]; then
  case "$APP" in *[!A-Za-z0-9\ ._+-]*) alert "Blocked: the app name is not allowed.";; esac
  "$OPEN" -a "$APP" "$REAL" 2>/dev/null || alert "Couldn't open it with \"$APP\". Is that app installed? You can change the app name in DMS Settings."
else
  "$OPEN" "$REAL" || alert "Couldn't open the file."
fi

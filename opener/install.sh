#!/bin/bash
# Installs "DMS Opener" in ~/Applications: a tiny helper that lets DMS open files
# from your Google Drive / OneDrive folders in Mac apps (e.g. GridCraft), straight
# from their real location, so saving updates the original file.
# Read open.sh (next to this file) to see exactly what it is allowed to do.
set -euo pipefail
BASE="${DMS_OPENER_BASE:-https://nicinicoxz.github.io/DMS-app/opener}"
APP="$HOME/Applications/DMS Opener.app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Installing DMS Opener…"
mkdir -p "$HOME/Applications"
cat > "$TMP/opener.applescript" <<'AS'
on open location theURL
	set helper to (POSIX path of (path to me)) & "Contents/Resources/open.sh"
	do shell script "/bin/bash " & quoted form of helper & " " & quoted form of theURL
end open location

on run
	display dialog "DMS Opener is installed. It works in the background: use the Open buttons in DMS." buttons {"OK"} default button 1 with title "DMS Opener"
end run
AS
rm -rf "$APP"
/usr/bin/osacompile -o "$APP" "$TMP/opener.applescript"
/usr/bin/curl -fsSL "$BASE/open.sh" -o "$APP/Contents/Resources/open.sh"
chmod 755 "$APP/Contents/Resources/open.sh"

PL="$APP/Contents/Info.plist"
PB=/usr/libexec/PlistBuddy
$PB -c "Delete :CFBundleURLTypes" "$PL" 2>/dev/null || true
$PB -c "Add :CFBundleURLTypes array" "$PL"
$PB -c "Add :CFBundleURLTypes:0 dict" "$PL"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLName string DMS Opener" "$PL"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$PL"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string dms-open" "$PL"
$PB -c "Set :CFBundleIdentifier local.dms.opener" "$PL" 2>/dev/null || $PB -c "Add :CFBundleIdentifier string local.dms.opener" "$PL"
$PB -c "Add :LSUIElement bool true" "$PL" 2>/dev/null || $PB -c "Set :LSUIElement true" "$PL"

/usr/bin/codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"
echo "Done. DMS Opener is in ~/Applications. Go back to DMS and click an Open button."

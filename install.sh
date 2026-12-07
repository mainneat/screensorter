#!/bin/bash
# screensorter — macOS
# Saves screenshots & screen recordings to ~/Screenshots instead of the Desktop,
# then auto-sorts them into dated subfolders:  ~/Screenshots/2026-12/2026-12-07/
#
# Install:    bash install.sh
# Uninstall:  bash install.sh --uninstall

set -e

BASE="$HOME/Screenshots"
APP_DIR="$HOME/.screensorter"
SORTER="$APP_DIR/sort.sh"
LABEL="com.local.screensorter"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
UID_NUM="$(id -u)"
LINK="$HOME/Desktop/Screenshots"   # shortcut on the Desktop

if [ "$(uname)" != "Darwin" ]; then
  echo "screensorter only works on macOS." >&2
  exit 1
fi

if [ "$1" = "--uninstall" ]; then
  launchctl bootout "gui/$UID_NUM" "$PLIST" 2>/dev/null || true
  rm -f "$PLIST"
  rm -rf "$APP_DIR"
  defaults delete com.apple.screencapture location 2>/dev/null || true
  killall SystemUIServer 2>/dev/null || true
  # Remove the Desktop shortcut only if it is ours
  if [ -L "$LINK" ] && [ "$(readlink "$LINK")" = "$BASE" ]; then rm -f "$LINK"; fi
  echo "screensorter uninstalled. Screenshots go back to the Desktop. Your files in $BASE are untouched."
  exit 0
fi

mkdir -p "$BASE" "$APP_DIR" "$HOME/Library/LaunchAgents"

# 1. The sorter: moves every file sitting at the root of ~/Screenshots into YYYY-MM/YYYY-MM-DD/
cat > "$SORTER" <<'EOF'
#!/bin/bash
# screensorter — sorts files at the root of ~/Screenshots into YYYY-MM/YYYY-MM-DD/
BASE="$HOME/Screenshots"
sleep 1   # let macOS finish writing the file
for f in "$BASE"/*; do
  [ -f "$f" ] || continue
  name="$(basename "$f")"
  case "$name" in .*) continue ;; esac          # skip temp/hidden files
  ts="$(stat -f %B "$f")"                        # file creation date
  dest="$BASE/$(date -r "$ts" +%Y-%m)/$(date -r "$ts" +%Y-%m-%d)"
  mkdir -p "$dest"
  target="$dest/$name"
  if [ -e "$target" ]; then                       # never overwrite
    case "$name" in
      *.*) stem="${name%.*}"; ext=".${name##*.}" ;;
      *)   stem="$name";      ext="" ;;
    esac
    n=2
    while [ -e "$dest/$stem ($n)$ext" ]; do n=$((n+1)); done
    target="$dest/$stem ($n)$ext"
  fi
  mv -n "$f" "$target"
done
EOF
chmod +x "$SORTER"

# 2. Background agent: runs the sorter whenever ~/Screenshots changes
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>$SORTER</string></array>
  <key>WatchPaths</key>
  <array><string>$BASE</string></array>
  <key>ThrottleInterval</key><integer>2</integer>
</dict>
</plist>
EOF

launchctl bootout "gui/$UID_NUM" "$PLIST" 2>/dev/null || true
if ! launchctl bootstrap "gui/$UID_NUM" "$PLIST"; then
  echo "Error: could not load the background agent ($LABEL)." >&2
  echo "Try: launchctl bootout gui/$UID_NUM/$LABEL  then run this installer again." >&2
  exit 1
fi

# 3. Tell macOS to save screenshots & recordings there
defaults write com.apple.screencapture location "$BASE"
killall SystemUIServer 2>/dev/null || true

# 4. Shortcut on the Desktop, so the folder stays one click away.
#    The real folder stays in ~/Screenshots: ~/Desktop is protected by macOS privacy
#    permissions (TCC) and the background agent could be silently blocked there.
if [ -L "$LINK" ] && [ "$(readlink "$LINK")" = "$BASE" ]; then
  :   # already there
elif [ -e "$LINK" ] || [ -L "$LINK" ]; then
  echo "Note: $LINK already exists, so no Desktop shortcut was added." >&2
elif ! ln -s "$BASE" "$LINK" 2>/dev/null; then
  echo "Note: could not add a Desktop shortcut (Terminal may need access to the Desktop folder)." >&2
fi

# Sort anything already there
/bin/bash "$SORTER"

echo "screensorter installed. Screenshots now go to $BASE (shortcut on your Desktop), sorted by date."

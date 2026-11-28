#!/bin/bash
# Builds SideButtons, installs it to ~/Applications and starts it now and at
# every login. Safe to run again after a change.
set -euo pipefail
cd "$(dirname "$0")"

label="com.b0nsun9.SideButtons"
app="$HOME/Applications/SideButtons.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"

echo "Building..."
swift build -c release
bin="$(swift build -c release --show-bin-path)/SideButtons"

rm -rf build/SideButtons.app
mkdir -p build/SideButtons.app/Contents/MacOS
cp "$bin" build/SideButtons.app/Contents/MacOS/SideButtons
cp Resources/Info.plist build/SideButtons.app/Contents/Info.plist

# Sign with the first Apple Development certificate, found here rather than
# written down, so that macOS keeps the Accessibility permission across
# rebuilds. Override with SIGN_IDENTITY.
identity="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')}"
if [ -z "$identity" ]; then
    identity="-"
    echo "warning: no Apple Development certificate found, signing ad hoc."
    echo "         macOS will ask for the Accessibility permission again after every rebuild."
fi
codesign --force --sign "$identity" build/SideButtons.app

# Stop a running copy and wait until launchd has let go of it.
if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
    for _ in $(seq 20); do
        launchctl print "$domain/$label" >/dev/null 2>&1 || break
        sleep 0.25
    done
fi

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$app"
cp -R build/SideButtons.app "$app"

cat > "$agent" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$label</string>
    <key>ProgramArguments</key>
    <array>
        <string>$app/Contents/MacOS/SideButtons</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
PLIST
launchctl bootstrap "$domain" "$agent"

echo "Installed. If asked, allow SideButtons under System Settings > Privacy & Security > Accessibility."

#!/bin/bash
# Stops SideButtons and removes every trace of it: the login agent, the
# Accessibility permission and the app. This source folder is left alone.
set -euo pipefail

label="com.b0nsun9.SideButtons"
app="$HOME/Applications/SideButtons.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"

if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
    for _ in $(seq 20); do
        pgrep -x SideButtons >/dev/null || break
        sleep 0.25
    done
    echo "Stopped SideButtons."
fi

# Before deleting the app: tccutil looks the bundle ID up through the app.
# Try even if the app is already gone (it may still be in the Trash), and say
# so when it cannot.
if ! tccutil reset Accessibility "$label" 2>/dev/null; then
    if [ -d "$app" ]; then
        echo "warning: could not reset the permission; remove SideButtons from the Accessibility list by hand."
    else
        echo "note: the app was already gone, so the permission could not be reset."
        echo "      If SideButtons is still in the Accessibility list, remove it by hand."
    fi
fi

if [ -f "$agent" ]; then
    rm "$agent"
    echo "Removed $agent"
fi
if [ -d "$app" ]; then
    rm -rf "$app"
    echo "Removed $app"
fi
echo "SideButtons is uninstalled."

#!/bin/bash
# Checks uninstall.sh in a throwaway home folder, with stand-ins for
# launchctl, pgrep and tccutil, so the real install is never touched.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home"

# Nothing is loaded or running. tccutil records its call and fails, as it
# does when it cannot find the app.
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/launchctl"
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/pgrep"
printf '#!/bin/sh\necho "$@" >> "%s/tccutil.log"\nexit 1\n' "$tmp" > "$tmp/bin/tccutil"
chmod +x "$tmp/bin/"*

# The app was already deleted by hand: the permission reset must still be
# tried, and the user told to check the list when it fails.
out="$(HOME="$tmp/home" PATH="$tmp/bin:$PATH" "$repo/uninstall.sh" 2>&1)"
if ! grep -q "reset Accessibility com.b0nsun9.SideButtons" "$tmp/tccutil.log" 2>/dev/null; then
    echo "FAIL: uninstall.sh did not try to reset the permission when the app was already gone"
    exit 1
fi
if ! grep -q "by hand" <<<"$out"; then
    echo "FAIL: uninstall.sh did not say to remove the permission by hand"
    exit 1
fi
echo "PASS: uninstall.sh resets the permission even when the app is already gone"

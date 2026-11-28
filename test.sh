#!/bin/bash
# Runs the unit tests, then the uninstall script's test.
#
# With Swift 6.4's default build system, a rebuild with no changes sometimes
# drops the Swift Testing macro plugin and fails with "plugin for module
# 'TestingMacros' not found". Loading the plugin explicitly avoids that.
set -euo pipefail
cd "$(dirname "$0")"

plugin="$(dirname "$(xcrun -f swift)")/../lib/swift/host/plugins/testing/libTestingMacros.dylib"
if [ -f "$plugin" ]; then
    swift test -Xswiftc -load-plugin-library -Xswiftc "$plugin" "$@"
else
    swift test "$@"
fi

Tests/uninstall-test.sh

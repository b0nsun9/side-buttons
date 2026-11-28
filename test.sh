#!/bin/bash
# Runs the unit tests.
#
# With Swift 6.4's default build system, a rebuild with no changes sometimes
# drops the Swift Testing macro plugin and fails with "plugin for module
# 'TestingMacros' not found". Loading the plugin explicitly avoids that.
set -euo pipefail
cd "$(dirname "$0")"

plugin="$(dirname "$(xcrun -f swift)")/../lib/swift/host/plugins/testing/libTestingMacros.dylib"
if [ -f "$plugin" ]; then
    exec swift test -Xswiftc -load-plugin-library -Xswiftc "$plugin" "$@"
fi
exec swift test "$@"

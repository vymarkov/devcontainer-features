#!/bin/bash

# Scenario: launcher 0.22.0 pinned to 0.22.0 while 0.23.0 is the newest release.
# This proves the pin selects the version instead of following latest.

set -e

source dev-container-features-test-lib

export DEVBOX_NO_PROMPT=1

check "runtime pinned for remote user" bash -c "grep -qx '0.22.0' \"\${HOME}/.cache/devbox/current-version\""
check "devbox version stays on 0.22.0" bash -c "test \"\$(devbox version)\" = 0.22.0"

reportResults

#!/bin/bash

# Scenario: launcher 0.23.0, runtime pinned to 0.23.0, remote user vscode.

set -e

source dev-container-features-test-lib

export DEVBOX_NO_PROMPT=1

check "test runs as remote user vscode" bash -c "test \"$(id -un)\" = vscode"
check "devbox is on PATH" which devbox
check "launcher is executable" bash -c "test -x /usr/local/bin/devbox"
check "launcher marker records 0.23.0" bash -c "grep -qx '0.23.0' /usr/local/share/devbox-feature/launcher-version"
check "runtime pinned for remote user" bash -c "grep -qx '0.23.0' \"\${HOME}/.cache/devbox/current-version\""
check "runtime pinned for root" bash -c "sudo -n grep -qx '0.23.0' /root/.cache/devbox/current-version"
check "devbox version reports pinned runtime" bash -c "test \"\$(devbox version)\" = 0.23.0"

reportResults

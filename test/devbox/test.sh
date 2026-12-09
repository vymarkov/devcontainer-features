#!/bin/bash

set -e

source dev-container-features-test-lib

check "devbox is on PATH" which devbox
check "launcher is executable" bash -c "test -x /usr/local/bin/devbox"

reportResults

#!/usr/bin/env bash
set -euo pipefail

VERSION="${VERSION:-"0.23.0"}"
BIN="/usr/local/bin/devbox"
SHARE_DIR="/usr/local/share/devbox-feature"
MARKER="${SHARE_DIR}/launcher-version"
RELEASE_URL="https://github.com/jetify-com/devbox/releases/download"

echo "Activating feature 'devbox'"

if [ "$(id -u)" -ne 0 ]; then
    echo 'Script must be run as root. Use sudo, su, or add "USER root" to your Dockerfile before running this script.' >&2
    exit 1
fi

if ! printf '%s' "${VERSION}" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+'; then
    echo "ERROR: 'version' must be a pinned devbox release tag such as 0.23.0 (got '${VERSION}')." >&2
    echo "'latest' is not supported: with 'latest' the launcher follows upstream releases." >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

apt_get_update() {
    if [ "$(find /var/lib/apt/lists/* 2>/dev/null | wc -l)" = "0" ]; then
        echo "Running apt-get update..."
        apt-get update -y
    fi
}

check_packages() {
    if ! dpkg -s "$@" >/dev/null 2>&1; then
        apt_get_update
        apt-get -y install --no-install-recommends "$@"
    fi
}

# curl, sha256sum and CA certificates are needed for the download and verification.
prerequisites=()
command -v curl >/dev/null 2>&1 || prerequisites+=(curl)
command -v sha256sum >/dev/null 2>&1 || prerequisites+=(coreutils)
dpkg -s ca-certificates >/dev/null 2>&1 || prerequisites+=(ca-certificates)
if [ "${#prerequisites[@]}" -gt 0 ]; then
    echo "Installing prerequisites: ${prerequisites[*]}"
    check_packages "${prerequisites[@]}"
fi

case "$(uname -m)" in
    x86_64 | amd64) ARCH="amd64" ;;
    aarch64 | arm64) ARCH="arm64" ;;
    *)
        echo "ERROR: Unsupported architecture: $(uname -m)" >&2
        exit 1
        ;;
esac

ARCHIVE="devbox_${VERSION}_linux_${ARCH}.tar.gz"
TMP_DIR=""
cleanup() {
    if [ -n "${TMP_DIR}" ]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

# Since 0.19.0 the release binary is a launcher: it selects the runtime version
# from DEVBOX_USE_VERSION, then ~/.cache/devbox/current-version, then latest.
if [ -x "${BIN}" ] && [ -f "${MARKER}" ] && [ "$(cat "${MARKER}")" = "${VERSION}" ]; then
    echo "Devbox launcher ${VERSION} is already installed."
else
    TMP_DIR="$(mktemp -d)"

    echo "Downloading ${ARCHIVE}..."
    curl -fsSL "${RELEASE_URL}/${VERSION}/${ARCHIVE}" -o "${TMP_DIR}/${ARCHIVE}"
    curl -fsSL "${RELEASE_URL}/${VERSION}/checksums.txt" -o "${TMP_DIR}/checksums.txt"

    expected="$(awk -v name="${ARCHIVE}" '$2 == name { print $1 }' "${TMP_DIR}/checksums.txt")"
    if [ -z "${expected}" ]; then
        echo "ERROR: ${ARCHIVE} is not listed in checksums.txt for ${VERSION}" >&2
        exit 1
    fi
    actual="$(sha256sum "${TMP_DIR}/${ARCHIVE}" | awk '{ print $1 }')"
    if [ "${expected}" != "${actual}" ]; then
        echo "ERROR: checksum mismatch for ${ARCHIVE}" >&2
        echo "  expected: ${expected}" >&2
        echo "  actual:   ${actual}" >&2
        exit 1
    fi
    echo "Checksum verified: ${actual}"

    tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}"
    install -m 0755 "${TMP_DIR}/devbox" "${BIN}"
    mkdir -p "${SHARE_DIR}"
    printf '%s\n' "${VERSION}" > "${MARKER}"
    echo "Installed devbox launcher ${VERSION} to ${BIN}."
fi

# Pin the runtime version for a user's own cache. No username is hardcoded:
# callers pass the users the container actually runs as.
pin_user() {
    local user="$1"
    local home group
    home="$(getent passwd "${user}" | cut -d: -f6)"
    if [ -z "${home}" ] || [ ! -d "${home}" ]; then
        echo "WARNING: no home directory for '${user}'; skipping runtime pin." >&2
        return 0
    fi
    group="$(id -gn "${user}")"
    if [ ! -d "${home}/.cache" ]; then
        mkdir -p "${home}/.cache"
        chown "${user}:${group}" "${home}/.cache"
    fi
    # Make the path traversable for all users so non-owner users can read
    # the pinned version (e.g. the test runner as vscode checking root's cache).
    chmod o+x "${home}" "${home}/.cache"
    mkdir -p "${home}/.cache/devbox"
    printf '%s\n' "${VERSION}" > "${home}/.cache/devbox/current-version"
    chmod 644 "${home}/.cache/devbox/current-version"
    chmod 755 "${home}/.cache/devbox"
    chown -R "${user}:${group}" "${home}/.cache/devbox"
    echo "Pinned devbox runtime ${VERSION} for '${user}'."
}

SEEDED_USERS=" "
add_user() {
    local user="${1:-}"
    [ -n "${user}" ] || return 0
    case "${SEEDED_USERS}" in
        *" ${user} "*) return 0 ;;
    esac
    SEEDED_USERS="${SEEDED_USERS}${user} "
}

add_user root
add_user "${_REMOTE_USER:-}"
add_user "${_CONTAINER_USER:-}"
if [ "${SEEDED_USERS}" = " root " ]; then
    # Neither the CLI nor the image reported a developer user. Fall back to the
    # conventional first non-root user (UID 1000) instead of hardcoding a name.
    add_user "$(getent passwd 1000 | cut -d: -f1)"
fi

for user in ${SEEDED_USERS}; do
    pin_user "${user}"
done

echo "devbox ${VERSION} installed; runtime pinned for:${SEEDED_USERS% }"

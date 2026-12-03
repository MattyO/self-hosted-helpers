#!/usr/bin/env bash
# Bootstrap SSH on a fresh host: installs ansible locally, downloads the
# enable-ssh playbook, and runs it against localhost.
#
# Usage:
#   curl -fsSL <raw-url-of-this-script> | bash
#   wget -qO- <raw-url-of-this-script>  | bash
#
# Optional environment variables:
#   ENABLE_SSH_BASE_URL  Where to download the playbook from.
#                        Defaults to the raw GitHub copy in this repo.
#
# Extra arguments are passed straight through to ansible-playbook:
#   ./enable-ssh.sh -v --list-tasks

set -euo pipefail

BASE_URL="${ENABLE_SSH_BASE_URL:-https://raw.githubusercontent.com/MattyO/self-hosted-helpers/main}"
PLAYBOOK="enable-ssh.yml"

WORK_DIR="$(mktemp -d /tmp/enable-ssh.XXXXXX)"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "==> Working in temporary directory: $WORK_DIR"

if ! command -v python3 &>/dev/null; then
    echo "error: python3 is required but was not found in PATH" >&2
    exit 1
fi

echo "==> Downloading playbook: $PLAYBOOK"
if command -v curl &>/dev/null; then
    curl -fsSL "$BASE_URL/$PLAYBOOK" -o "$WORK_DIR/$PLAYBOOK"
elif command -v wget &>/dev/null; then
    wget -qO "$WORK_DIR/$PLAYBOOK" "$BASE_URL/$PLAYBOOK"
else
    echo "error: neither curl nor wget is available" >&2
    exit 1
fi

echo "==> Installing ansible locally (temporary venv)"
python3 -m venv "$WORK_DIR/venv"
"$WORK_DIR/venv/bin/pip" install --quiet --upgrade pip ansible-core

BECOME_ARGS=()
if [[ "${EUID}" -ne 0 ]]; then
    # Only ask for a sudo password when we aren't already root.
    BECOME_ARGS=(--ask-become-pass)
fi

echo "==> Running enable-ssh playbook locally"
exec "$WORK_DIR/venv/bin/ansible-playbook" \
    -i localhost, -c local \
    "$WORK_DIR/$PLAYBOOK" \
    "${BECOME_ARGS[@]}" \
    "$@" < /dev/tty

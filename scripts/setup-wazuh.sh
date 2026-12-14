#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WAZUH="$ROOT/infrastructure/wazuh"
VERSION="v4.14.11"

echo "[AEGIS] Preparing Wazuh $VERSION"

if [ -e "$WAZUH/upstream" ]; then
    echo "[AEGIS] Existing installation detected."
    echo "[AEGIS] No modification performed."
    exit 0
fi

git clone --depth 1 --branch "$VERSION" \
    https://github.com/wazuh/wazuh-docker.git \
    "$WAZUH/upstream"

cd "$WAZUH/upstream"

echo "[AEGIS] Checking configuration patches"

git apply --check \
    "$WAZUH/config/docker-compose.patch" \
    "$WAZUH/config/wazuh-manager.patch"

git apply \
    "$WAZUH/config/docker-compose.patch" \
    "$WAZUH/config/wazuh-manager.patch"

echo "[AEGIS] Wazuh configuration ready."
echo "[AEGIS] Localhost port restrictions applied."
echo "[AEGIS] Vulnerability Detection disabled."
echo "[AEGIS] Active Response configuration applied."

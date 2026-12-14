#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANAGER="single-node-wazuh.manager-1"

echo "[AEGIS] Installing custom detection rules"

for rule in "$ROOT"/detections/rules/*.xml; do

    filename="$(basename "$rule")"

    sudo docker cp "$rule" \
        "$MANAGER:/var/ossec/etc/rules/$filename"

    sudo docker exec "$MANAGER" \
        chown root:wazuh "/var/ossec/etc/rules/$filename"

    sudo docker exec "$MANAGER" \
        chmod 640 "/var/ossec/etc/rules/$filename"

    echo "[OK] $filename"

done

echo "[AEGIS] Validating rules"

sudo docker exec "$MANAGER" \
    /var/ossec/bin/wazuh-analysisd -t

echo "[AEGIS] Rules installed successfully."
echo "[AEGIS] Restart the manager to activate the rules."

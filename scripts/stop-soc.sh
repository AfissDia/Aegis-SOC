#!/usr/bin/env bash
set -euo pipefail

CONTAINERS=(
    aegis-wazuh-agent
    aegis-squid
    aegis-suricata
    aegis-juice-shop
    single-node-wazuh.dashboard-1
    single-node-wazuh.manager-1
    single-node-wazuh.indexer-1
)

for container in "${CONTAINERS[@]}"; do
    if sudo docker inspect "$container" >/dev/null 2>&1; then
        sudo docker stop "$container"
    fi
done

echo "[AEGIS] SOC stopped. Persistent data preserved."

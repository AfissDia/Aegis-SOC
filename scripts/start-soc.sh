#!/usr/bin/env bash
set -euo pipefail

sudo docker start single-node-wazuh.indexer-1
sudo docker start single-node-wazuh.manager-1
sudo docker start single-node-wazuh.dashboard-1

sudo docker start aegis-juice-shop
sudo docker start aegis-suricata
sudo docker start aegis-squid
sudo docker start aegis-wazuh-agent

echo "[AEGIS] Containers started. Services may still be initializing."

sudo docker ps

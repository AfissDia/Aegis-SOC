#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFRA="$ROOT/infrastructure"
SCRIPTS="$ROOT/scripts"
WAZUH="$INFRA/wazuh/upstream/single-node"

echo "======================================"
echo "       AEGIS SOC - DEPLOYMENT"
echo "======================================"

# 1. Prerequisites
echo "[1/10] Checking prerequisites"

for cmd in git python3 curl docker; do
    command -v "$cmd" >/dev/null || {
        echo "[ERROR] Missing dependency: $cmd"
        exit 1
    }
done

sudo docker compose version

# Protect existing infrastructure
for container in \
    single-node-wazuh.manager-1 \
    single-node-wazuh.indexer-1 \
    single-node-wazuh.dashboard-1 \
    aegis-wazuh-agent \
    aegis-juice-shop \
    aegis-suricata \
    aegis-squid
do
    if sudo docker inspect "$container" >/dev/null 2>&1; then
        echo "[ERROR] Existing container: $container"
        echo "Use start-soc.sh for an existing deployment."
        exit 1
    fi
done

# Required Linux logs
for logfile in /var/log/auth.log /var/log/syslog; do
    if [ ! -f "$logfile" ]; then
        echo "[ERROR] Missing Linux log: $logfile"
        exit 1
    fi
done

# OpenSearch prerequisite
sudo sysctl -w vm.max_map_count=262144

# 2. Wazuh preparation
echo "[2/10] Preparing Wazuh"

bash "$SCRIPTS/setup-wazuh.sh"

# 3. Certificates
echo "[3/10] Generating certificates"

cd "$WAZUH"

sudo docker compose \
    -f generate-indexer-certs.yml \
    run --rm generator

# 4. Wazuh deployment
echo "[4/10] Deploying Wazuh"

sudo docker compose up -d

echo "[AEGIS] Waiting for Wazuh Manager"

READY=0

for attempt in $(seq 1 60); do
    if sudo docker exec single-node-wazuh.manager-1 \
        /var/ossec/bin/agent_control -l >/dev/null 2>&1
    then
        READY=1
        break
    fi
    sleep 5
done

if [ "$READY" -ne 1 ]; then
    echo "[ERROR] Wazuh Manager not ready"
    exit 1
fi

# 5. Lab preparation
echo "[5/10] Preparing laboratory"

bash "$SCRIPTS/init-response-lab.sh"

sudo docker network inspect aegis-target >/dev/null 2>&1 ||
    sudo docker network create \
    --subnet 172.19.0.0/16 aegis-target

sudo docker volume inspect aegis-web-logs >/dev/null 2>&1 ||
    sudo docker volume create aegis-web-logs

# 6. Juice Shop
echo "[6/10] Deploying Juice Shop"

cd "$INFRA/juice-shop"
sudo docker compose up -d

# 7. Network monitoring
echo "[7/10] Deploying Suricata and Squid"

cd "$INFRA/suricata"

NETWORK_ID="$(sudo docker network inspect \
    -f '{{.Id}}' aegis-target)"

mkdir -p logs

printf 'SURICATA_INTERFACE=br-%s\n' \
    "${NETWORK_ID:0:12}" > .env

sudo docker compose up -d

cd "$INFRA/squid"

mkdir -p logs

sudo docker compose pull

PROXY_UID="$(sudo docker run --rm \
    --entrypoint id ubuntu/squid:latest -u proxy)"

PROXY_GID="$(sudo docker run --rm \
    --entrypoint id ubuntu/squid:latest -g proxy)"

sudo chown "$PROXY_UID:$PROXY_GID" logs
sudo chmod 750 logs

sudo docker compose up -d

# 8. Wazuh Agent
echo "[8/10] Deploying Wazuh Agent"

cd "$INFRA/juice-shop"

sudo docker compose -f compose.agent.yml up -d

READY=0

for attempt in $(seq 1 60); do
    if sudo docker exec aegis-wazuh-agent \
        test -s /var/ossec/etc/ossec.conf
    then
        READY=1
        break
    fi
    sleep 5
done

if [ "$READY" -ne 1 ]; then
    echo "[ERROR] Wazuh Agent not ready"
    exit 1
fi

bash "$SCRIPTS/configure-agent.sh"

# 9. Detection and response
echo "[9/10] Installing detection and response"

bash "$SCRIPTS/install-detections.sh"
bash "$SCRIPTS/install-active-response.sh"

sudo docker restart single-node-wazuh.manager-1
sudo docker restart aegis-wazuh-agent

# 10. Validation
echo "[10/10] Checking infrastructure"

echo "[AEGIS] Waiting for service initialization"
sleep 30

bash "$SCRIPTS/validate-soc.sh"

echo "======================================"
echo "       AEGIS SOC - DEPLOYED"
echo "======================================"
echo "Wazuh:      https://localhost"
echo "Juice Shop: http://localhost:3000"
echo "Squid:      localhost:3128"
echo "======================================"

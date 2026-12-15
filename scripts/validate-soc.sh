#!/usr/bin/env bash
set -euo pipefail

echo "===== AEGIS SOC HEALTH CHECK ====="

echo
echo "[1] Running containers"
sudo docker ps --format "table {{.Names}}\t{{.Status}}"

echo
echo "[2] Wazuh Dashboard"
curl -ksS --max-time 10 -o /dev/null \
-w "HTTP status: %{http_code}\n" https://localhost/

echo
echo "[3] Juice Shop"
curl -sS --max-time 10 -o /dev/null \
-w "HTTP status: %{http_code}\n" http://localhost:3000/

echo
echo "[4] Wazuh agents"
sudo docker exec single-node-wazuh.manager-1 \
/var/ossec/bin/agent_control -l

echo
echo "[5] Detection configuration"
sudo docker exec single-node-wazuh.manager-1 \
/var/ossec/bin/wazuh-analysisd -t

echo
echo "[6] System resources"
df -h /
free -h

echo
echo "[AEGIS] Health check completed."

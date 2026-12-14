#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT="aegis-wazuh-agent"
DEST="/var/ossec/active-response/bin/aegis-response.py"

echo "[AEGIS] Installing Active Response"

sudo docker cp \
    "$ROOT/response/scripts/aegis-response.py" \
    "$AGENT:$DEST"

sudo docker exec "$AGENT" chown root:wazuh "$DEST"

sudo docker exec "$AGENT" chmod 750 "$DEST"

sudo docker exec "$AGENT" \
    python3 -m py_compile "$DEST"

echo "[AEGIS] Active Response script installed."

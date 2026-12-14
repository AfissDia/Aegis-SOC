#!/usr/bin/env bash

MANAGER="single-node-wazuh.manager-1"
PASS=0
FAIL=0

test_rule() {
    local expected="$1"
    local level="$2"
    local decoder="$3"
    local event="$4"

    if printf '%s\n' "$event" | sudo docker exec -i "$MANAGER" \
        /var/ossec/bin/wazuh-logtest -q \
        -U "$expected:$level:$decoder"
    then
        echo "[PASS] Rule $expected"
        PASS=$((PASS+1))
    else
        echo "[FAIL] Rule $expected"
        FAIL=$((FAIL+1))
    fi
}

echo "=================================="
echo " AEGIS SOC - Network Tests"
echo "=================================="

test_rule 110022 9 json \
'{"timestamp":"2026-12-11T00:00:00.000000+0000","event_type":"alert","src_ip":"172.19.0.50","dest_ip":"172.19.0.2","src_port":45678,"dest_port":3000,"proto":"TCP","alert":{"action":"allowed","signature_id":1000002,"signature":"AEGIS IDS - Port Scan","category":"Attempted Information Leak","severity":2}}'

test_rule 110023 8 squid-accesslog \
'100 172.19.0.50 TCP_MISS/200 4096 GET http://172.19.0.2:3000/test.exe - HIER_DIRECT/172.19.0.2 application/octet-stream'

test_rule 110024 8 squid-accesslog \
'100 172.19.0.50 TCP_MISS/200 128 POST http://172.19.0.2:3000/beacon - HIER_DIRECT/172.19.0.2 application/json'

echo "=================================="
echo "PASS: $PASS"
echo "FAIL: $FAIL"
echo "=================================="

exit "$((FAIL > 0))"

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
echo " AEGIS SOC - Web Detection Tests"
echo "=================================="

test_rule 110010 10 web-accesslog \
'172.19.0.10 - - [10/Dec/2026:17:00:00 +0000] "GET /search?q=union%20select HTTP/1.1" 200 30 "-" "AEGIS-Test"'

test_rule 110011 9 web-accesslog \
'172.19.0.10 - - [10/Dec/2026:17:00:00 +0000] "GET /files/../test HTTP/1.1" 200 30 "-" "AEGIS-Test"'

test_rule 110012 7 web-accesslog \
'172.19.0.10 - - [10/Dec/2026:17:00:00 +0000] "GET /.env HTTP/1.1" 200 30 "-" "AEGIS-Test"'

echo "=================================="
echo "PASS: $PASS"
echo "FAIL: $FAIL"
echo "=================================="

exit "$((FAIL > 0))"

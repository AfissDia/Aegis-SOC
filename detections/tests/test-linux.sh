#!/usr/bin/env bash
set -euo pipefail

MANAGER="single-node-wazuh.manager-1"

PASS=0
FAIL=0

test_rule() {
    local id="$1"
    local level="$2"
    local name="$3"
    local logs="$4"
    local output

    output=$(printf '%s\n' "$logs" |
        sudo docker exec -i "$MANAGER" \
        /var/ossec/bin/wazuh-logtest 2>&1)

    if grep -qE "id: '$id'" <<< "$output" &&
       grep -qE "level: '$level'" <<< "$output"; then
        echo "[PASS] Rule $id - $name"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] Rule $id - $name"
        echo "$output"
        FAIL=$((FAIL + 1))
    fi
}

echo "=================================="
echo " AEGIS SOC - Linux Detection Tests"
echo "=================================="

# T1110 - Repeated SSH failures
BRUTE_FORCE=$(for i in $(seq 1 6); do
    echo "Dec 16 01:00:0$i aegis sshd[1234]: Invalid user testuser from 192.0.2.10 port 45678"
done)

test_rule 110013 10 "SSH Brute Force" "$BRUTE_FORCE"

# T1078 - Successful PAM session
test_rule 110014 5 "Successful PAM Session" \
'Dec 16 01:01:00 aegis sshd[1234]: pam_unix(sshd:session): session opened for user testuser by (uid=0)'

# T1548.003 - Privileged sudo execution
test_rule 110015 6 "Privileged Sudo Execution" \
'Dec 16 01:02:00 aegis sudo: testuser : TTY=pts/0 ; PWD=/home/testuser ; USER=root ; COMMAND=/usr/bin/id'

# T1059.004 - Privileged Unix shell
test_rule 110016 7 "Privileged Unix Shell" \
'Dec 16 01:03:00 aegis sudo: testuser : TTY=pts/0 ; PWD=/home/testuser ; USER=root ; COMMAND=/bin/bash'

# T1136.001 - Local account creation
test_rule 110017 8 "Local Account Creation" \
'Dec 16 01:04:00 aegis useradd[1234]: new user: name=aegis-test, UID=1500, GID=1500, home=/home/aegis-test, shell=/bin/bash'

echo "=================================="
echo "PASS: $PASS"
echo "FAIL: $FAIL"
echo "=================================="

exit "$((FAIL > 0))"

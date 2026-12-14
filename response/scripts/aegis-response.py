#!/usr/bin/python3

import json
import sys
import hashlib
import shutil
import uuid
from pathlib import Path
from datetime import datetime, timezone

BASE = Path("/opt/aegis/response-lab")
AUDIT = BASE / "responses.jsonl"

def timestamp():
    return datetime.now(timezone.utc).isoformat()

def write_json(path, data):
    path.write_text(json.dumps(data, indent=2))

def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    message = json.loads(sys.stdin.readline())

    if message.get("command") != "add":
        return

    alert = message["parameters"]["alert"]
    rule = str(alert["rule"]["id"])

    if str(alert.get("agent", {}).get("id")) != "001":
        return

    actions = {
        "110030": "AR-01",
        "110031": "AR-02",
        "110032": "AR-03",
        "110033": "AR-04",
        "110034": "AR-05"
    }

    if rule not in actions:
        return

    action = actions[rule]
    token = uuid.uuid4().hex[:12]

    result = {
        "timestamp": timestamp(),
        "playbook": action,
        "rule_id": rule,
        "status": "SUCCESS"
    }

    try:
        # AR-01 : Incident recording
        if rule == "110030":
            target = BASE / "incidents" / f"incident-{token}.json"
            write_json(target, {
                "incident_id": token,
                "status": "OPEN",
                "created_at": timestamp(),
                "alert": alert
            })

        # AR-02 : Integrity snapshot
        elif rule == "110031":
            hashes = {}
            for file in (BASE / "files").iterdir():
                if file.is_file() and not file.is_symlink():
                    hashes[file.name] = sha256(file)

            write_json(
                BASE / "integrity" / f"snapshot-{token}.json",
                hashes
            )

        # AR-03 : File quarantine
        elif rule == "110032":
            source = BASE / "files" / "suspicious.txt"
            target = BASE / "quarantine" / f"{token}-suspicious.txt"

            if source.is_symlink() or not source.is_file():
                raise RuntimeError("Invalid quarantine source")

            result["sha256"] = sha256(source)
            shutil.move(str(source), str(target))
            result["destination"] = str(target)

        # AR-04 : Configuration recovery
        elif rule == "110033":
            source = BASE / "baseline" / "application.conf"
            target = BASE / "files" / "application.conf"

            if source.is_symlink() or target.is_symlink():
                raise RuntimeError("Symbolic link rejected")

            shutil.copyfile(source, target)
            result["sha256"] = sha256(target)

        # AR-05 : Evidence collection
        elif rule == "110034":
            write_json(
                BASE / "evidence" / f"evidence-{token}.json",
                {
                    "collected_at": timestamp(),
                    "alert": alert
                }
            )

    except Exception as exc:
        result["status"] = "ERROR"
        result["error"] = str(exc)

    with AUDIT.open("a") as logfile:
        logfile.write(json.dumps(result) + "\n")

if __name__ == "__main__":
    main()

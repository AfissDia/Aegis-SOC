#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAB="$ROOT/infrastructure/juice-shop/response-lab"

mkdir -p "$LAB"/{quarantine,baseline,files,incidents,evidence,integrity}

touch "$LAB/triggers.log"

if [ ! -e "$LAB/baseline/application.conf" ]; then
    printf 'debug=false\n' > "$LAB/baseline/application.conf"
fi

if [ ! -e "$LAB/files/application.conf" ]; then
    cp "$LAB/baseline/application.conf" \
       "$LAB/files/application.conf"
fi

echo "[AEGIS] Active Response laboratory initialized."

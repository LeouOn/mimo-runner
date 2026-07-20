#!/usr/bin/env bash
# run-mimo.sh - daily launcher for peng-mimo interactive chat
# Usage from Windows:
#   wsl -d Ubuntu-24.04 -- bash ~/run-mimo.sh
#
# Or from inside WSL:
#   bash ~/run-mimo.sh
#
# Environment variables (override as needed):
#   SNAP       - path to the MiMo-V2.5 colibrì container (default: ~/mimo25_i4)
#   NGEN       - max tokens per response (default: 150)
#   CTX        - max chat context in tokens (default: 4096)
#   THINK      - set to 1 to enable MiMo's reasoning block (default: off,
#                since reasoning consumes token budget before visible response)

set -euo pipefail

PENG_DIR="${HOME}/peng-mimo"
SNAP="${SNAP:-${HOME}/mimo25_i4}"

if [ ! -f "${PENG_DIR}/c/mimo" ]; then
    echo "ERROR: peng engine not found at ${PENG_DIR}/c/mimo" >&2
    echo "Run setup-peng.sh first." >&2
    exit 1
fi

if [ ! -d "${SNAP}" ] || [ -z "$(ls -A "${SNAP}" 2>/dev/null)" ]; then
    echo "ERROR: model directory ${SNAP} does not exist or is empty" >&2
    echo "Download with:" >&2
    echo "  hf download fivetech/MiMo-V2.5-colibri-peng-int4 --local-dir ${SNAP}" >&2
    exit 1
fi

cd "${PENG_DIR}/c"
SNAP="${SNAP}" python3 chat_peng.py "$@"

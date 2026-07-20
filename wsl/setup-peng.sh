#!/usr/bin/env bash
# setup-peng.sh - Linux-side setup for peng-mimo + MiMo-V2.5
# Run inside WSL2 Ubuntu (24.04+ recommended) by setup.ps1.
#
# This script automates exactly what the peng-mimo README documents manually:
#   https://github.com/FiveTechSoft/peng-mimo#how-to-use-it
# All credit for the engine itself belongs to FiveTechSoft; this is a thin
# automation wrapper.

set -euo pipefail

PENG_DIR="${HOME}/peng-mimo"
MODEL_DIR="${HOME}/mimo25_i4"

echo "=== Linux-side peng-mimo setup ==="
echo "Engine target dir: ${PENG_DIR}"
echo "Model target dir:  ${MODEL_DIR}"
echo ""

# 1. Install build dependencies
echo "[1/4] Installing build dependencies (requires sudo)..."
sudo apt-get update -qq
sudo apt-get install -y build-essential gcc make python3 python3-pip git

# 2. Clone peng-mimo (FiveTechSoft's fork of colibrì for MiMo)
echo ""
echo "[2/4] Cloning peng-mimo..."
if [ -d "${PENG_DIR}/.git" ]; then
    echo "  Already cloned at ${PENG_DIR}, pulling latest..."
    git -C "${PENG_DIR}" pull --ff-only
else
    git clone -b peng https://github.com/FiveTechSoft/peng-mimo.git "${PENG_DIR}"
fi

# 3. Build the engine
echo ""
echo "[3/4] Building the peng engine..."
cd "${PENG_DIR}/c"
make mimo

if [ ! -f ./mimo ]; then
    echo "ERROR: build failed - ./mimo binary not found" >&2
    exit 1
fi
echo "  Engine built: $(realpath ./mimo)"

# 4. Create model directory
echo ""
echo "[4/4] Preparing model directory..."
mkdir -p "${MODEL_DIR}"

cat <<EOF

=== Linux-side setup complete ===

Engine:    ${PENG_DIR}/c/mimo
Model dir: ${MODEL_DIR}  (empty - download next)

Next steps:

  1. Download the MiMo-V2.5 colibrì int4 container (~152 GB):
       pip install --user --upgrade huggingface_hub
       hf download fivetech/MiMo-V2.5-colibri-peng-int4 --local-dir ${MODEL_DIR}

     Or the smaller zstd-compressed variant (~109 GB, ~18% slower streaming):
       hf download fivetech/MiMo-V2.5-colibri-peng-int4-zstd --local-dir ${MODEL_DIR}z

  2. Verify with a one-shot prompt:
       cd ${PENG_DIR}/c
       PROMPT='The capital of France is' NGEN=8 TEMP=0 SNAP=${MODEL_DIR} ./mimo 64 4 8

  3. Interactive chat:
       python3 ${PENG_DIR}/c/chat_peng.py

Important notes:
  - Keep the model on the WSL2 ext4 filesystem (~/), NEVER under /mnt/c
    (9p mount is too slow for the random expert reads).
  - Expected throughput on Ryzen 7 PRO 7840U (60 GB RAM, Gen4 NVMe):
    ~0.3 tok/s cold, ~0.5-1.0 tok/s warm with cache hits.
  - The engine auto-sizes its expert cache based on free RAM. More RAM
    means better cache hit rate means faster decode.

EOF

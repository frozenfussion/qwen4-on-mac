#!/bin/bash
# Download Unsloth's Qwen4-35B-A3B UD-Q4_K_XL (2 shards, ~36 GB) plus the vision projector.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
# The Xet transfer backend stalled on this Mac (150 KB in a minute). Plain HTTPS did ~25 MB/s, so turn Xet off.
export HF_HUB_DISABLE_XET=1
QUANT="${1:-UD-Q4_K_XL}"
echo "=== download $QUANT started $(date '+%H:%M:%S %Z') ==="
# Two separate calls: a second name after --include is read as a filename and the pattern is ignored.
hf download unsloth/Qwen4-35B-A3B-GGUF mmproj-F16.gguf --local-dir models/Qwen4-35B-A3B-GGUF || exit 1
rc=0
hf download unsloth/Qwen4-35B-A3B-GGUF --include "$QUANT/*" --local-dir models/Qwen4-35B-A3B-GGUF || rc=$?
echo "=== download ended $(date '+%H:%M:%S %Z') exit $rc ==="
du -sh models/Qwen4-35B-A3B-GGUF/* || true
exit "$rc"

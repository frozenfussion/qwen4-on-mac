#!/bin/bash
# Install the Hugging Face CLI in uv's user tool environment and OpenCode in tools/.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"

missing=0
for tool in uv npm cmake git; do
  if ! command -v "$tool" >/dev/null; then
    case $tool in
      uv) hint="Install uv from docs.astral.sh/uv/getting-started/installation/." ;;
      npm) hint="Install Node.js with npm from nodejs.org." ;;
      cmake) hint="Install CMake from cmake.org/download and add cmake to PATH." ;;
      git) hint="Install Apple's Command Line Tools with xcode-select --install." ;;
    esac
    printf 'Missing %s. %s\n' "$tool" "$hint" >&2
    missing=1
  fi
done
if (( missing )); then exit 1; fi

if ! command -v hf >/dev/null; then
  uv tool install 'huggingface_hub[hf_xet]'
fi
npm install --prefix tools opencode-ai@1.19.6

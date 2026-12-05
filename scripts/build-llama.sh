#!/bin/bash
# Clone llama.cpp master and build it with Metal (on by default on Apple Silicon).
set -euo pipefail
cd "$(dirname "$0")/.."
# Xcode 26.2 is active but the Command Line Tools ship the macOS 27.2 SDK; mixing them breaks the linker.
# Use the Command Line Tools toolchain for this build only (no system change).
if [[ -d /Library/Developer/CommandLineTools/SDKs ]]; then
  export DEVELOPER_DIR=/Library/Developer/CommandLineTools
fi
echo "=== llama.cpp build started $(date '+%H:%M:%S %Z') ==="
if [ ! -d llama.cpp ]; then git clone --depth 1 https://github.com/ggml-org/llama.cpp; fi
cd llama.cpp
if [[ -n ${LLAMA_REF:-} ]]; then
  ref=$LLAMA_REF
  # A shallow fetch needs the full ID when the recorded build is no longer master.
  if [[ $ref == 0a06981 ]]; then ref=0a069810e605f3d5486bfea489164dba46647614; fi
  if ! commit=$(git rev-parse --verify --quiet --end-of-options "${ref}^{commit}"); then
    git fetch --depth 1 origin "$ref"
    commit=$(git rev-parse --verify 'FETCH_HEAD^{commit}')
  fi
  git checkout --detach "$commit"
fi
rm -rf build
git log -1 --format='commit %h  %cd  %s'
cmake -B build -DBUILD_SHARED_LIBS=OFF -DGGML_METAL=ON -DLLAMA_CURL=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release -j "$(sysctl -n hw.ncpu)" --target llama-server llama-cli llama-bench llama-gguf-split
echo "=== build ended $(date '+%H:%M:%S %Z') exit 0 ==="
ls -la build/bin
./build/bin/llama-server --version

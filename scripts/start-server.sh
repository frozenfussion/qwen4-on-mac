#!/bin/bash
# Serve the local GGUF in the foreground with the settings used in run 2.
set -euo pipefail
cd "$(dirname "$0")/.."

server=llama.cpp/build/bin/llama-server
models=models/Qwen4-35B-A3B-GGUF
quant=${QUANT:-UD-Q4_K_XL}
port=${PORT:-9931}
ctx=${CTX:-32768}
thinking=${THINKING-on}
projector=$models/mmproj-F16.gguf

if [[ ! $port =~ ^[0-9]+$ ]]; then
  echo 'PORT must be a numeric TCP port.' >&2
  exit 1
fi
if [[ ! $ctx =~ ^[0-9]+$ ]]; then
  echo 'CTX must be a numeric context size.' >&2
  exit 1
fi
if [[ $thinking != on && $thinking != off ]]; then
  echo 'THINKING must be on or off.' >&2
  exit 1
fi
if [[ ! -f $server || ! -x $server ]]; then
  echo "Missing executable $server. Run scripts/build-llama.sh." >&2
  exit 1
fi
shopt -s nullglob
shards=("$models/$quant/"*-00001-of-*.gguf)
if [[ ${#shards[@]} != 1 || ! -f ${shards[0]:-} ]]; then
  printf 'Expected one first model shard in %s/%s. Run scripts/download-model.sh %q.\n' "$models" "$quant" "$quant" >&2
  exit 1
fi
args=(-m "${shards[0]}")
if [[ ${NO_VISION:-0} != 1 ]]; then
  if [[ ! -f $projector ]]; then
    printf 'Missing %s. Run scripts/download-model.sh %q.\n' "$projector" "$quant" >&2
    exit 1
  fi
  args+=(--mmproj "$projector")
fi
args+=(--load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU
       -c "$ctx" --alias qwen4-35b-a3b --host 127.0.0.1 --port "$port")
if [[ $thinking == off ]]; then
  args+=(--reasoning off --temp 0.7 --top-p 0.8 --top-k 20 --min-p 0.0 --presence-penalty 1.5)
else
  args+=(--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0)
fi
if [[ ${NO_MTP:-0} != 1 ]]; then
  args+=(--spec-type draft-mtp --spec-draft-n-max 2)
fi

printf 'Web chat: http://127.0.0.1:%s/\n' "$port"
printf '%q ' "$server" "${args[@]}"
printf '\n'
exec "$server" "${args[@]}"

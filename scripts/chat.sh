#!/bin/bash
# Open the local model in OpenCode, with playground as its working directory.
set -euo pipefail
cd "$(dirname "$0")/.."

port=${PORT:-9931}
if [[ ! $port =~ ^[0-9]+$ ]]; then
  echo 'PORT must be a numeric TCP port.' >&2
  exit 1
fi
api="http://127.0.0.1:$port/v1"
if [[ $port != 9931 ]]; then
  printf 'For PORT=%s, edit config/opencode.json baseURL to %s.\n' "$port" "$api" >&2
fi
if ! curl --noproxy '*' -fsS --max-time 5 "$api/models" >/dev/null; then
  printf 'No server answered at %s/models. Run PORT=%q scripts/start-server.sh.\n' "$api" "$port" >&2
  exit 1
fi
client=$PWD/tools/node_modules/.bin/opencode
if [[ ! -x $client ]]; then
  client=opencode
  if ! command -v opencode >/dev/null; then
    echo 'OpenCode is missing. Run scripts/install-tools.sh.' >&2
    exit 1
  fi
fi
export OPENCODE_CONFIG="$PWD/config/opencode.json"
mkdir -p playground
cd playground
exec "$client" "$@"

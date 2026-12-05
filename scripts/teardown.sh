#!/bin/bash
# Preview project cleanup, or stop the local server and remove the listed items with --yes.
set -euo pipefail
script=$(readlink -f "${BASH_SOURCE[0]}")
cd "$(dirname "$script")/.."

apply=0
global=0
logout=0
for option in "$@"; do
  case $option in
    --yes) apply=1 ;;
    --global) global=1 ;;
    --logout) logout=1 ;;
    *) echo "Usage: $0 [--yes] [--global] [--logout]" >&2; exit 2 ;;
  esac
done

fail() { echo "$*" >&2; exit 1; }
repo=$(pwd -P)
[[ -f $repo/scripts/teardown.sh && -f $repo/config/opencode.json && -f $repo/scripts/start-server.sh ]] ||
  fail "Not the qwen4-on-mac folder: $repo"
[[ ${HOME:-} == /* && -d $HOME ]] || fail 'HOME must be an existing absolute directory.'
user_home=$(cd "$HOME" && pwd -P)
[[ $user_home != / && $repo != / && $repo != "$user_home" ]] || fail 'Unsafe project or home directory.'
export PATH="$HOME/.local/bin:$PATH"

hf_cache=${HF_HUB_CACHE:-${HF_HOME:-$user_home/.cache/huggingface}/hub}
# Normalize separators before comparing paths. Refuse traversal and root caches.
while [[ $hf_cache == *//* ]]; do hf_cache=${hf_cache//\/\//\/}; done
hf_cache=${hf_cache%/}
[[ $hf_cache == /* && $hf_cache/ != */../* && $hf_cache/ != */./* ]] ||
  fail "Unsafe Hugging Face cache path: $hf_cache"
hf_model=models--unsloth--Qwen4-35B-A3B-GGUF
targets=("$repo/llama.cpp" "$repo/models" "$repo/tools" "$repo/playground"
         "$hf_cache/$hf_model" "$hf_cache/.locks/$hf_model")
if (( global )); then
  targets+=("$user_home/.config/opencode" "$user_home/.local/share/opencode"
            "$user_home/.cache/opencode" "$user_home/.local/state/opencode")
fi

# Only the literal targets above may reach rm. A link at the leaf can be
# unlinked safely, but a link higher up could redirect removal elsewhere.
check_target() {
  local path=$1 parent
  [[ $path == /* && $path != / && $path != "$user_home" &&
     $user_home != "$path/"* && $path != "$repo" && $repo != "$path/"* ]] ||
    fail "Unsafe cleanup path: $path"
  parent=${path%/*}
  while [[ -n $parent && $parent != "$repo" && $parent != "$user_home" ]]; do
    [[ ! -L $parent ]] || fail "Unsafe parent of $path: $parent"
    parent=${parent%/*}
  done
}

size_of() {
  if [[ -e $1 || -L $1 ]]; then
    du -sh "$1" | awk '{print $1}'
  else
    printf '0 (absent)'
  fi
}

server="$repo/llama.cpp/build/bin/llama-server"
server_pids() {
  local records status=0 record
  [[ -f $server ]] || return 0
  # Match the executable mapped by the process, including older launches
  # without a PID file. Other checkouts may have the same process name.
  records=$(lsof -nP -a -c '/^llama-server$/' -d txt -Fp "$server" 2>&1) || status=$?
  [[ $status == 1 && -z $records ]] && return 0  # lsof found no matches
  if (( status != 0 )); then echo "$records" >&2; return 1; fi
  while IFS= read -r record; do
    [[ $record == ftxt ]] && continue
    [[ $record =~ ^p([1-9][0-9]*)$ ]] || { echo "$record" >&2; return 1; }
    printf '%s\n' "${BASH_REMATCH[1]}"
  done <<< "$records"
}

if (( apply )); then echo 'Applying teardown.'; else echo 'Dry run. Pass --yes to apply.'; fi
if (( global )); then echo 'These are shared with any other OpenCode/hf use on this Mac'; fi
echo 'Free disk before:'
df -h "$repo"
for path in "${targets[@]}"; do
  check_target "$path"
  size=$(size_of "$path")
  printf 'Remove %s  [%s]\n' "$path" "$size"
done

if (( logout )); then echo 'Run hf auth logout'; fi
if (( global )); then
  uv_dir=${UV_TOOL_DIR:-${XDG_DATA_HOME:-$user_home/.local/share}/uv/tools}
  if command -v uv >/dev/null; then uv_dir=$(uv tool dir); fi
  hf_tool="$uv_dir/huggingface-hub"
  size=$(size_of "$hf_tool")
  printf 'Run uv tool uninstall huggingface-hub  [%s at %s]\n' "$size" "$hf_tool"
fi

if [[ -L $repo/llama.cpp || -L $repo/llama.cpp/build || -L $repo/llama.cpp/build/bin || -L $server ]]; then
  fail "Cannot verify server ownership through a symlink: $server"
fi
if pids=$(server_pids); then
  printf 'Stop server %s  [PIDs: %s]\n' "$server" "${pids:-none}"
elif (( apply )); then
  fail 'Cannot identify the project server safely.'
else
  echo "Would check for and stop $server (process inspection unavailable)."
fi

if (( apply )); then
  if [[ -n $pids ]]; then
    while IFS= read -r pid; do
      current=$(server_pids)
      if grep -Fxq "$pid" <<< "$current"; then kill -TERM "$pid"; fi
    done <<< "$pids"
    for ((i=0; i<10; i++)); do
      current=$(server_pids)
      [[ -z $current ]] && break
      sleep 1
    done
    current=$(server_pids)
    [[ -z $current ]] || fail 'Project server is still running. Cleanup stopped.'
  fi
  if (( logout )) && command -v hf >/dev/null; then
    hf auth logout || echo 'hf logout failed, continuing' >&2
  fi
  if (( global )) && [[ -d $hf_tool ]]; then if command -v uv >/dev/null; then uv tool uninstall huggingface-hub || echo 'uv uninstall failed, continuing' >&2; else echo 'uv not found, skipped hf uninstall' >&2; fi; fi
  for path in "${targets[@]}"; do
    check_target "$path"
    rm -rf -- "$path"
  done
fi
echo 'Free disk after:'
df -h "$repo"

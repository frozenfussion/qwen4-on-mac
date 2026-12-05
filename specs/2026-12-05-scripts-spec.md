# Spec: user-facing scripts for qwen4-on-mac (2026-12-05)

## Why
The repo is a public how-to for running Unsloth's Qwen4-35B-A3B GGUF on an Apple Silicon Mac with llama.cpp and chatting through the llama-server web UI and OpenCode. The working commands are proven (see LOG.md and scripts/serve-test.sh). Readers need a few clean scripts that repeat exactly what worked, and a teardown that removes everything.

## Already exists (keep, may lightly tidy, do not change behaviour)
- scripts/build-llama.sh: shallow clone of llama.cpp master, Metal build. Uses DEVELOPER_DIR=/Library/Developer/CommandLineTools (needed on this Mac: Xcode 26.2 linker vs macOS 27.2 SDK). 
- scripts/download-model.sh: hf download with HF_HUB_DISABLE_XET=1, two separate calls (mmproj, then quant folder).
- scripts/quick-test.py, scripts/monitor.sh, config/opencode.json.

## Requirements
1. scripts/start-server.sh: starts llama-server in the foreground with the proven flags:
   `-m <shard 1> --mmproj <mmproj-F16> --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU -c $CTX --alias qwen4-35b-a3b --host 127.0.0.1 --port $PORT --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0 --spec-type draft-mtp --spec-draft-n-max 2`.
   Env overrides: QUANT (default UD-Q4_K_XL; finds the -00001-of-* shard in models/Qwen4-35B-A3B-GGUF/$QUANT), CTX (default 32768), PORT (default 9931), NO_MTP=1 drops the two --spec flags, NO_VISION=1 drops --mmproj, THINKING=off adds `--reasoning off --temp 0.7 --top-p 0.8 --presence-penalty 1.5` instead of the thinking sampling values. Clear error if the binary or model is missing, telling the user which script to run. Prints the URL of the web chat.
2. scripts/chat.sh: runs OpenCode from tools/node_modules/.bin/opencode (or `opencode` on PATH if the local one is missing) with OPENCODE_CONFIG pointing at config/opencode.json, working dir playground/ (created if missing). Checks the server answers on http://127.0.0.1:${PORT:-9931}/v1/models first and says to run start-server.sh if not.
3. scripts/install-tools.sh: installs the helpers locally, nothing global: `uv tool install 'huggingface_hub[hf_xet]'` (if `hf` missing) and `npm install --prefix tools opencode-ai@1.19.6`. Checks uv, npm, cmake, git exist and says how to get them if not. Does not use brew install (it upgrades shared packages).
4. scripts/teardown.sh: removes everything this project added. DRY RUN by default (prints what it would delete and the size of each); `--yes` actually deletes. Items: Qwen4-local folders llama.cpp/, models/, tools/, playground/; OpenCode's ~/.config/opencode, ~/.local/share/opencode, ~/.cache/opencode, ~/.local/state/opencode; `uv tool uninstall huggingface-hub`; any HF cache for unsloth/Qwen4-35B-A3B-GGUF under ~/.cache/huggingface/hub. Stops a running llama-server started from this folder first. Optional `--logout` also runs `hf auth logout` and `gh auth logout` is NOT touched. Never deletes LOG.md, logs/, bench/, scripts/, config/, specs/, README.md, .git. Never uses sudo. Uses `rm -rf` only on exact, absolute, checked paths (refuse empty or "/" or $HOME). Prints free disk before and after.
5. All scripts: `#!/bin/bash`, `set -euo pipefail` where safe, `cd "$(dirname "$0")/.."`, short header comment, work from any current directory, no hard-coded /Users/<name> paths, shellcheck-clean.
6. Remove scripts/serve-test.sh once start-server.sh covers it (keep its run logs).

## Must not change
config/opencode.json values, LOG.md, logs/, bench/, installed.md, the working flags above.

## Codex working rules
Only edit files inside this repo. No sudo, no installs, no network, do not run the scripts that delete or download (teardown with --yes, download-model.sh, build-llama.sh). You MAY run `bash -n` and `shellcheck` if present, and teardown.sh in dry-run mode, and start-server.sh with a missing-model QUANT to check the error. Do not commit. Write a short factual log to logs/codex-scripts.md with what you changed and real check results, ending with a table of the requirements 1-6 and PASS/FAIL.

## Acceptance
- `bash -n` passes on every script; shellcheck clean if available.
- `./scripts/teardown.sh` (dry run) lists all items with sizes and deletes nothing.
- `QUANT=NOPE ./scripts/start-server.sh` exits non-zero with a helpful message.
- start-server.sh run as-is produces exactly the proven flag set (echo the command before exec).

## Out of scope
README (written separately), the blog, GitHub publishing.

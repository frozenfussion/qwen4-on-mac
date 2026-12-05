# Installed for this project (teardown removes every line here)

| Time (MYT) | What | How installed | Where | How to remove |
|---|---|---|---|---|
| 16:35 | hf CLI 2.6.0 (huggingface_hub[hf_xet]) | `uv tool install` (isolated, NOT brew: brew wanted to upgrade 9 shared packages) | ~/.local/share/uv/tools/huggingface-hub, ~/.local/bin/hf, ~/.local/bin/tiny-agents | `uv tool uninstall huggingface-hub` |
| 16:36 | llama.cpp master (commit 0a06981), built from source | `git clone --depth 1` + cmake (scripts/build-llama.sh) | Qwen4/llama.cpp (496 MB) | delete Qwen4/llama.cpp |
| 16:40 | Qwen4-35B-A3B UD-Q4_K_XL GGUF + mmproj-F16 (~37 GB) | hf download | Qwen4/models/Qwen4-35B-A3B-GGUF (+ HF cache metadata in Qwen4/models/.../.cache) | delete Qwen4/models |
| 16:50 | OpenCode 1.19.6, Codex CLI 0.174.0, Claude Code 2.1.337 (npm, local to the project, no global install, no postinstall scripts run) | `npm install --prefix tools ...` | Qwen4/tools (930 MB) | delete Qwen4/tools |
| 16:49 | OpenCode data folders (created by our first `opencode --version`, birth time 16:49:28) | automatic | ~/.config/opencode, ~/.local/share/opencode, ~/.cache/opencode, ~/.local/state/opencode | delete those 4 folders |
| 17:17 | playground folder for OpenCode tests | mkdir | Qwen4/playground | delete Qwen4/playground |

## Teardown result (2026-12-05 19:38 MYT)

All rows above removed with `./scripts/teardown.sh --yes --global` (log: logs/teardown.log), plus the empty ~/.local/bin we had created. Verified each path is gone. Disk: 132 GB free before, 168 GB after.

Kept on purpose (Faysal didn't ask to log out): Hugging Face login (~/.cache/huggingface/token), GitHub login (gh), Claude Code CLI login (keychain), Codex login (was there before). Kept: LOG.md, logs/, bench/, blog/, scripts/, config/, specs/, README, the git repo.

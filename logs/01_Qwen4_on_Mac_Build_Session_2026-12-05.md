# 01 Qwen4 on Mac: build session (5 Dec 2026, MYT)

## What was done
Qwen4-35B-A3B (Unsloth UD-Q4_K_XL GGUF) running on a MacBook Pro M3 Pro 36 GB with llama.cpp built from master, chatting through llama-server's web UI and OpenCode. Scripts written by Codex (gpt-6.2-astra, high) and reviewed twice by Claude Code (Opus). Repo pushed private to github.com/frozenfussion/qwen4-on-mac.

## Timeline
| Time | Step |
|---|---|
| 16:00-16:31 | Research, plan, Faysal's decisions and go |
| 16:32 | Folder, logs, tmux session `qwen4` with 4 titled tiles |
| 16:35 | hf CLI via uv (brew wanted to upgrade 9 shared packages) |
| 16:36-16:37 | llama.cpp build: failed once (Xcode 26.2 vs SDK 27.2), fixed with CLT toolchain, built in ~90 s |
| 16:39 | Faysal: Hugging Face device login |
| 16:40-17:12 | Download: --include gotcha, Xet stall, fixed with HF_HUB_DISABLE_XET=1, 36 GB in 23 min |
| 16:50 | OpenCode, Codex, Claude Code installed into tools/ |
| 16:51 | Faysal: Claude Code login |
| 17:12-17:16 | Server runs: fits, ~30 tok/s; MTP 37 / 50 tok/s |
| 17:18 | OpenCode writes and runs code with the local model |
| 17:20-17:35 | Codex scripts, Opus review 1 (APPROVE WITH FIXES), Codex fix round |
| 17:37-17:40 | Real tests of THINKING=off and chat.sh guard, Opus review 2 (READY AFTER FIXES), README fixes, log sanitizing, history squashed |
| 17:40 | Faysal: GitHub device login; repo created PRIVATE and pushed |

## Mistakes and lessons
| Mistake | Rule |
|---|---|
| Typed a shell line into an open Claude Code prompt in a tile | Check the tile is at the shell prompt before typing |
| First commit had home-folder paths in logs | Sanitize before the first commit that might be published; squash before pushing |
| `hf download --include a b` ignores the pattern | One file or pattern per call |
| Wrote some log times by hand ahead of the clock | Always stamp with `date` |

## State left behind
llama-server running (SERVER tile), OpenCode open (OPENCODE tile), tmux session `qwen4` (2 windows). Logins on this Mac: HF, GitHub (gh), Claude Code CLI, Codex (pre-existing). Everything installed is listed in installed.md.

## Open items
| Item | Needs Faysal? |
|---|---|
| Read README on GitHub, say go to make the repo public | Yes |
| Teardown (`./scripts/teardown.sh --yes --global`, logouts?) after he has tried it | Yes, his go and which logins to keep |
| Blog post for faysalaziz.com from LOG.md | Later |

## Addendum: publish and teardown (19:04-19:39)
| Time | Step |
|---|---|
| 19:04 | Faysal approved the README; repo made public. First push got a 403 "repository is disabled" for a few seconds, then worked |
| 19:20 | README: Safari -> Chrome (Faysal) |
| 19:34 | Mac audio died: model's wired memory ~30.8 GB vs ~30.5 GB macOS limit, so coreaudio couldn't start. Lesson for the blog: on 36 GB the model leaves no room for the rest of macOS |
| 19:38 | Faysal: tear down. Server stopped (first stop command missed it, caught by the dry run), teardown.sh --yes --global, 36 GB freed, all paths verified gone. Logins kept |

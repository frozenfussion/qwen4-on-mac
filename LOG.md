# Qwen4 on Mac: running log

Goal: run Unsloth's Qwen4-35B-A3B GGUF locally on a MacBook Pro (M3 Pro, 36 GB unified memory), chat with it (llama-server web UI + OpenCode), log every step for a blog post on faysalaziz.com, publish a public repo `qwen4-on-mac`, then tear everything down.

---

## STANDING RULES (set by Faysal, 2026-12-05 16:31 MYT)

1. Log every step here as it happens, with the time in MYT. Tables for results.
2. Everything runs visibly in tmux session `qwen4` (open it with `Watch Qwen4.command`). Nothing hidden.
3. Faysal does all logins himself with device codes in the SHELL tile. No token or password ever goes in a log, the chat or the repo.
4. Do not touch the Windows desktop or the Chrome browser (another Claude is working there).
5. Every install is recorded in `installed.md` so teardown can remove all of it. Teardown at the end is mandatory.
6. README and blog text: Faysal's voice. Gen X casual, no emojis, never em dashes, "..." for pauses.
7. Codex (best model, high reasoning) writes scripts; Claude Code reviews. Both in visible tiles.

## Project facts

| Fact | Value |
|---|---|
| Machine | MacBook Pro, Apple M3 Pro, 36 GB unified memory, macOS 27.2.1 |
| Free disk at start | ~175 GB |
| GPU wired limit | `iogpu.wired_limit_mb = 0` (macOS default) |
| Model | unsloth/Qwen4-35B-A3B-GGUF, quant UD-Q4_K_XL (36.2 GB, 2 shards). Fallback UD-IQ4_XS (32 GB) |
| Runtime | llama.cpp `llama-server`, built from master (Qwen4 support from PR #33626) |
| Front ends | llama-server built-in web chat; OpenCode via OpenAI-compatible /v1 |
| Public repo | github.com/frozenfussion/qwen4-on-mac |
| Already on the Mac before we started | brew, tmux, git, cmake, uv, node/npm, Xcode, gh (login broken) |
| Sources | https://unsloth.ai/docs/models/qwen4 ; https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF ; https://opencode.ai/docs/en/providers/ |

---

## 2026-12-05: Planning (read-only)

- 16:00 Faysal asked: try Qwen4 35B (Unsloth GGUF) on this 36 GB Mac, tidy folders, a chat app (maybe OpenCode), log every step for a blog, public repo, then tear down.
- 16:00 Checked: `Development/AI/Qwen4` existed and was empty. Codex CLI, Claude Code CLI, OpenCode, Ollama, LM Studio, llama.cpp not installed.
- 16:0x Research: Qwen4-35B-A3B released 4 Dec 2026, Apache 2.0, MoE 35B total / 3B active, 1M context, vision, thinking modes. Unsloth memory table: 4-bit needs ~21-25 GB because the "engram" n-gram table can stay on SSD (mmap).
- 16:29 Faysal: Q4_K_XL OK "as long as it fits". Asked why not Q4_K_M. Answer: UD-Q4_K_M 35.2 GB vs UD-Q4_K_XL 36.2 GB, only XL has published quality numbers (KLD 0.0375, top-1 93.2%) and it's Unsloth's Mac pick.
- 16:29 Faysal: use both Codex (lots of credit, best model) and Claude Code. Log in to HF before downloading. Device-code logins. Don't touch the Windows desktop / Chrome.
- 16:30 Watch method: Mac Terminal app, double-click `Watch Qwen4.command`.
- 16:31 Repo name: `qwen4-on-mac`. README full instructions in Faysal's voice.
- 16:31 Faysal: "go. Remember, log everything, and also we have to tear down everything after we are done."

---

## 2026-12-05: Build day
- 16:32 Folder layout created: LOG.md, installed.md, .gitignore, logs/, scripts/, config/, bench/, blog/screenshots/, models/ (git-ignored). `Watch Qwen4.command` added for Faysal.
- 16:32 tmux session `qwen4` started with 4 titled tiles: SHELL, SERVER, OPENCODE, MONITOR. Each tile's output is also saved to logs/tile-*.log. MONITOR runs scripts/monitor.sh (memory pressure, swap, top memory users every 5 s).
- 16:35 Tried `brew install hf`. Brew wanted to also upgrade 9 shared packages (openssl, sqlite, xz...) and warned Xcode 26.2 is "outdated" (wants 27.0). Said no: upgrades can't be cleanly torn down later.
- 16:35 Installed hf CLI 2.6.0 with `uv tool install 'huggingface_hub[hf_xet]'` instead. Isolated, one-line uninstall. Recorded in installed.md.
- 16:35 Waiting for Faysal to run `hf auth login` (device code) in the SHELL tile.
- 16:35 Started llama.cpp build (scripts/build-llama.sh, shallow clone of master, Metal on) in the SERVER tile. Output in logs/build-llama.log.
- 16:36 Build attempt 1 FAILED in 10 s at the CMake compiler check: `ld: tapi error: malformed file ... MacOSX27.2.sdk ... unknown architecture arm64e.x1-macos`. Cause: xcode-select points at Xcode 26.2 (old linker), but clang picks the Command Line Tools' macOS 27.2 SDK, which the old linker can't read. Log kept as logs/build-llama-attempt1-failed.log. llama.cpp master at commit 0a06981 (5 Dec 2026, "qwen4exp : normalize the MTP hidden input...").
- 16:36 Fix: build with `DEVELOPER_DIR=/Library/Developer/CommandLineTools` (Apple clang 21, ld-27106.1), set inside the build script only. No system setting changed. Test compile+link OK. Build attempt 2 started.
- 16:37 Build attempt 2 OK in about 90 s. llama-server, llama-cli, llama-bench, llama-gguf-split in llama.cpp/build/bin. `llama-server --version`: commit 0a06981, AppleClang 21.0.0.
- 16:39 Flags check on this build: --load-mode, --lazy-mode, -ot, --moe-cache-mib, --ple, --spec-type draft-mtp, --reasoning, --mmproj all exist. Default port is 9931. Built-in chat UI ("Llama Chat") on by default.
- 16:39 File sizes on HF for UD-Q4_K_XL: shard 1 = 24.72 GB (the model), shard 2 = 11.52 GB (the engram n-gram table, same size as engram IQ4_NL). So about 25 GB has to sit in GPU memory; the 11.5 GB engram can stay on the SSD with --lazy-mode on. Will also grab mmproj-F16.gguf (0.9 GB) for image input.
- 16:39 Faysal logged in to Hugging Face with the device code (`hf auth whoami` shows his user). No token in any log.
- 16:40 Download started in the SHELL tile: scripts/download-model.sh -> models/Qwen4-35B-A3B-GGUF (UD-Q4_K_XL 2 shards + mmproj-F16.gguf, ~37 GB). Output in logs/download.log.
- 16:41 Gotcha: `hf download repo --include "UD-Q4_K_XL/*" "mmproj-F16.gguf"` treats the second name as a filename and IGNORES the --include pattern (UserWarning), so only mmproj downloaded. Fixed the script to do two separate calls. Restarted at 16:44 (mmproj already there, so it's skipped).
- 16:46 Download attempt 2 stalled: the file sat at 402 MB with zero growth. Stopped it.
- 16:47 Attempt 3 also crawled: 150 KB in a minute. Raw speed test with curl to the same HF file: ~25 MB/s. So the network is fine and the problem is HF's Xet transfer backend on this Mac.
- 16:49 Fix: `HF_HUB_DISABLE_XET=1` in scripts/download-model.sh (plain HTTPS). Attempt 4 running at ~21 MB/s, so ~30 min for 36 GB. mmproj-F16.gguf (0.9 GB) already done.
- 16:50 `brew install opencode` would also upgrade the shared pcre2 package, so skipped brew again.
- 16:50 Installed OpenCode 1.19.6 (`opencode-ai`, the stable npm package per opencode.ai docs), Codex CLI 0.174.0 and Claude Code 2.1.337 with `npm install --prefix tools`, all inside the project folder (930 MB). Teardown = delete tools/. Ran in the OPENCODE tile.
- 16:50 Login check: Codex = "Logged in using ChatGPT" (Faysal's existing login, nothing to do). Claude Code CLI = not logged in. Codex models on his account: best is gpt-6.2-astra ("most capable model for complex coding"); will use it with high reasoning.
- 16:51 Wrote config/opencode.json (provider "llama.cpp" via @ai-sdk/openai-compatible, baseURL http://127.0.0.1:9931/v1, model id qwen4-35b-a3b = llama-server --alias, context 64K). Format from opencode.ai/docs/en/providers. OpenCode will be pointed at it with OPENCODE_CONFIG so nothing goes in ~/.config. git init in Qwen4 (branch main) for the public repo.
- 16:51 Faysal logged in to Claude Code (subscription login, browser approve). Claude Code CLI ready for reviews. Exited it in the OPENCODE tile. Download at 1.9 GB.
- 16:52 Small slip (mine): after login I typed a shell line into the still-open Claude Code prompt; it just answered that there was nothing to run. Interrupted, exited with /exit. Lesson: check the tile is back at the shell prompt before typing.
- 17:12 Download finished in 23 min (16:49 to 17:12). Shard 1 24,719,106,144 bytes, shard 2 11,520,258,240 bytes, mmproj-F16 899,283,200 bytes, all matching HF. 138 GB disk left.
- 17:12 Run 1 in SERVER tile: scripts/serve-test.sh (Unsloth flags: --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU, temp 1.0 / top-p 0.95 / top-k 20, ctx 32768, mmproj-F16 for images, alias qwen4-35b-a3b, 127.0.0.1:9931). Model loaded in about 27 s. Warnings only: MTP layer (blk.40) unused because speculative decoding is off; "Qwen-VL models need >=1024 image tokens for grounding".
- 17:14 It fits. Memory after load: wired 29.6 GB, compressor 4.2 GB, free 0.1 GB, macOS "free percentage" 9-11%, swap 384 MB (was 0). Tight but stable. llama-server's own CPU footprint only 2.5 GB, the rest is GPU buffers.
- 17:14 First answers (scripts/quick-test.py):

| Test | Thinking | Prompt speed | Output speed | Wall time |
|---|---|---|---|---|
| "What is a mixture-of-experts model?" | off | 36 tok @ 40.7 tok/s | 81 tok @ 29.8 tok/s | 3.6 s |
| Bat and ball riddle | on | 61 tok @ 111.9 tok/s | 105 tok @ 30.4 tok/s | 4.0 s |

  Got the riddle right (5 cents). Full output in bench/run1-ctx32k.txt.
- 17:15 More run-1 numbers: Python Fibonacci (code, thinking off) 240 tok @ 30.4 tok/s. Long prompt 4,357 tok read at 493 tok/s, then 30.3 tok/s output. Output speed is a flat ~30 tok/s.
- 17:16 Run 2: same flags + MTP speculative decoding `--spec-type draft-mtp --spec-draft-n-max 2` (Unsloth's tip; the MTP head is inside the GGUF). Reload took 3 s this time (files already in cache).

| Test (thinking off) | Run 1 plain | Run 2 MTP | Gain |
|---|---|---|---|
| Fibonacci code | 30.4 tok/s | 49.5 tok/s | 1.6x |
| MoE explanation (prose) | 29.8 tok/s | 37.4 tok/s | 1.25x |

  Memory with MTP: free percentage 8%, swap 698 MB. Still fine. Keeping MTP on.
- 17:18 OpenCode test (non-interactive, `opencode run` in Qwen4/playground with OPENCODE_CONFIG=config/opencode.json): "Create hello.py that prints the first 10 primes, run it, tell me the output." It wrote the file with the Write tool, ran `python3 hello.py` with the Bash tool, and reported [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]. 45 s end to end. Tool calling works with the local model, no extra flags.
- 17:18 Note: OpenCode makes ~/.config/opencode, ~/.local/share/opencode, ~/.cache/opencode, ~/.local/state/opencode on first run (born 16:49:28 when we checked its version). Added to installed.md for teardown.
- 17:20 OpenCode opened interactively in the OPENCODE tile for Faysal to try (Build agent, model "Qwen4 35B-A3B UD-Q4_K_XL (local)").
- 17:21 Commit 827944e: working setup, scripts, configs, logs. Repo commit email set to GitHub noreply (keeps Faysal's personal email out of a public repo).
- 17:22 Spec written: specs/2026-12-05-scripts-spec.md (start-server.sh, chat.sh, install-tools.sh, teardown.sh with dry-run default, no hard-coded paths).
- 17:23 New tmux window "dev" (Ctrl+b then n to switch) with CODEX and OPUS REVIEW tiles. Codex task 1 started: model line verified `gpt-6.2-astra`, reasoning effort high, sandbox workspace-write. Log: logs/codex-1-run.log.
- 17:22 Codex task 1 finished (exit 0, about 1.5 min). Added start-server.sh, chat.sh, install-tools.sh, teardown.sh; removed serve-test.sh; small fixes in build/download/monitor scripts. Its own table: all 6 requirements PASS (bash -n, teardown dry run listed 35G models + 930M tools and deleted nothing, QUANT=NOPE exits 1 with a hint). ShellCheck not installed. Report: logs/codex-scripts.md.
- 17:23 Opus review 1 started in OPUS REVIEW tile (Claude Code, --model claude-opus-5-5, read-only tools + write to its report). Waiting on Faysal to answer Claude Code's "trust this folder" prompt (his click, not mine).
- 17:30 Faysal approved the folder-trust prompt. Opus review 1 running.
- 17:32 Opus review 1 verdict: APPROVE WITH FIXES (logs/opus-1-review.md). It ran start-server.sh against a stub binary (exact 30 proven args) and teardown.sh in a sandbox with a fake HOME and spaces in paths. Must-fix before public: F1 teardown never checks it's really this project folder (a symlinked or copied script could target another folder's models/), F2 teardown deletes the shared ~/.config/opencode etc. and the hf tool, which would hurt readers who already use them. Also F3 CLT-only DEVELOPER_DIR, F4 hf logout failure aborts mid-teardown, F5 home-folder paths in published logs, F6-F10 small ones. Sending all to Codex.
- 17:32 Codex task 2 (fix round 1) started with resume --last; model line verified gpt-6.2-astra, reasoning high.
- 17:33 README.md drafted in Faysal's voice (no em dashes, '...' pauses), plus MIT LICENSE. Will align it with the final scripts after the re-review.
- 17:35 Codex fix round 1 done (exit 0): F1-F10 all addressed, F7/F8 marked untested (no server allowed in its sandbox). New scripts/sanitize-logs.sh for F5.
- 17:37 F7 tested for real: `THINKING=off ./scripts/start-server.sh` (first real run of the Codex script; echoed command matched the proven flags + the off-mode sampling). Asked "Is 1001 prime?" without disabling thinking in the request: no thinking text, correct answer (7 x 11 x 13), 45 tok/s. So `--reasoning off` works server-side.
- 17:38 Back to default `./scripts/start-server.sh` (thinking on, MTP, vision). Same question answered with a short think first. chat.sh with a wrong PORT prints the "start the server" hint.
- 17:36 Opus review 2 started (fix verification + README fact check).
- 17:36 Started `gh auth login --web --git-protocol https --scopes repo` in SHELL tile; device code posted to Faysal in the thread (codes are single-use and expire, not a secret worth hiding, but not logged here anyway).
- 17:38 Opus review 2 verdict: READY AFTER FIXES (logs/opus-2-review.md). F1-F10 all confirmed fixed (it re-ran sandbox teardowns incl. a real --yes in a fake HOME). Remaining: run the log sanitizer, and 7 README accuracy fixes (R1 don't claim 24/32 GB Macs work, only 36 GB was tested; R2 be honest that hf and OpenCode touch the home folder; R3 PORT also needs the config edit; R4 mention LLAMA_REF=0a06981; R5-R7 nits) plus S1 (teardown abort if uv missing).
- 17:40 Applied R1-R6 and S1 myself (README + one line in teardown.sh, bash -n OK). Kept R7 ("GGUF builds up the same day"): Unsloth's post and docs are dated 4 Dec 2026, same as the release. Ran ./scripts/sanitize-logs.sh --yes and swapped the `ls -l` owner name. Scan of everything that gets published: no home paths, no email, no tokens.
- 17:39 Squashed into one commit so the unsanitized logs from the first commit never reach GitHub history.
- 17:40 Faysal's GitHub device login done (gh, scopes repo). Created github.com/frozenfussion/qwen4-on-mac as PRIVATE and pushed commit e930eb2, so Faysal can read the README on GitHub first. Goes public only on his go.
- 19:04 Faysal: README "looks good... you can make it go public". Repo switched to PUBLIC.
- 19:04 First push after going public got a 403 "repository is disabled" (API said disabled=false). Retried after a few seconds, pushed fine. Looks like a short GitHub delay after the visibility change.
- 19:20 Faysal: README browser line Safari -> Chrome. Changed and pushed. Teardown on hold: the blog thread needs the model running for screenshots.
- 19:38 Faysal: "then just teardown... we don't need the model running for the blog". Why: with the model loaded, wired memory hit ~30.8 GB against macOS's ~30.5 GB limit, and macOS couldn't start audio (mic and speakers dead from 19:34, found by the mic thread). Stopped llama-server first (PID 37654). Wired memory went from ~30 GB to 3.5 GB.
- 19:38 Correction: my first stop command missed the process (bad pgrep pattern; wired memory read 3.5 GB anyway, so the GPU buffers had likely already been released). The teardown dry run then showed PID 37654 still alive. Sent TERM directly at 19:38:44 and it exited. No llama-server left.
- 19:38 Teardown dry run (`./scripts/teardown.sh --global`, logs/teardown-dryrun.log) listed 10 paths + the hf tool, sizes included.
- 19:38 Real teardown in the SHELL tile: `./scripts/teardown.sh --yes --global` (logs/teardown.log). Removed llama.cpp/ (490 MB), models/ (35 GB), tools/ (925 MB), playground/, the Qwen4 HF cache stub, OpenCode's 4 home folders (~71 MB), and the hf uv tool (22 MB). Also removed the empty ~/.local/bin we created. Free disk 132 GB -> 168 GB. Checked every path: all gone.
- 19:38 Logins left in place (Faysal hadn't said to log out): Hugging Face, GitHub, Claude Code CLI, Codex. Can be removed later with `hf auth logout`, `gh auth logout`, `claude /logout`.
- 19:39 My slip: pushed teardown logs that still had the home-folder path (shows the macOS username). Sanitized them in a follow-up commit; the path is still in commit 3928d83's history (force-push to rewrite it was blocked, needs Faysal's call).
- 19:39 Closed tmux session qwen4. Teardown complete.

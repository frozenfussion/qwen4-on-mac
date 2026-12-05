# Opus review 2: fix round 1 + README (2026-12-05)

**Verdict: READY AFTER FIXES.** All of F1 to F10 are fixed in the scripts. Before release, two README claims need correcting (R1, R2), and the sanitizer has to be run (F5).

## F1-F10 status (checked myself, sandbox only)
| ID | Fixed? | Evidence |
|---|---|---|
| F1 | Yes | Sandbox with spaces in paths and a fake HOME. Running the teardown symlink from `/` (in `other/bin`) now targets the real repo. A copy placed in a foreign `other/scripts/` exits 1 with "Not the qwen4-on-mac folder". |
| F2 | Yes | The default dry run lists 4 repo dirs plus 2 HF cache paths. `--global` adds the 4 OpenCode dirs, the uv uninstall and the shared-use warning. A real `--yes` in the sandbox removed only the repo targets and the Qwen4 cache. It kept `~/.config/opencode`, `models--other`, config/, scripts/ and logs/. |
| F3 | Yes | build-llama.sh:7-9 is guarded by `-d .../SDKs`. |
| F4 | Yes | teardown.sh:124-126: `command -v hf` check plus `\|\| echo`. |
| F5 | Tool only | The sanitizer works: in the sandbox, preview changed nothing and `--yes` turned `~/y` into `~/y`. **It has not been run on the real logs yet.** 11 files still hold `~`. |
| F6 | Yes | The external cache was picked up via `HF_HOME`, and `../` was refused (exit 1). |
| F7 | Yes | start-server.sh:22-25 and 47. Tested for real per LOG 17:37 (bench/run3: no thinking text, 45 tok/s). |
| F8 | Yes | The inline override is gone and a hint is printed instead. The LOG 17:38 test covers the port guard. |
| F9 | Yes | start-server.sh:14-21. |
| F10 | Yes | `%Z` is in build, download and monitor. `LLAMA_REF` maps 0a06981 to the full SHA. |

The README has no non-ASCII characters at all, so no em or en dashes. It has no secrets and no `/Users/` paths. Every flag and command it shows (`--yes --global --logout`, `NO_MTP NO_VISION THINKING PORT CTX QUANT`, `download-model.sh UD-IQ4_XS`, `quick-test.py "..." off`) matches the scripts. Its numbers match LOG.md and bench: 23 min at ~21 MB/s, 27 s/3 s load, wired 29.6 GB, swap 0.7 GB, ~30, 37.4 and 49.5 tok/s, 1.25x/1.6x, 4,357 tok at 493 tok/s, 24.7+11.5+0.9 GB, ~90 s build, 9% free. The `listening on http://127.0.0.1:9931` string matches the server logs.

## Findings
| ID | Sev | file:line | Problem | Exact fix |
|---|---|---|---|---|
| F5 | **High (release step)** | logs/*.log (codex-1-run, codex-2-run, build-llama, download, build-llama-attempt1-failed, download-attempt1-mmproj-only, opus-1-review.md) | `~` paths are still in files that will be published. | Run `./scripts/sanitize-logs.sh --yes` right before the release commit, then `grep -rl /Users/ logs bench` should print nothing. |
| R1 | Med | README.md:36 | "32 GB of memory or more ... Got 24 GB? Use `UD-IQ4_XS`" is not backed by the log. Only 36 GB was tested, with 8-9% free. LOG.md:24 lists UD-IQ4_XS at 32 GB, which is not a 24 GB fit. | Replace it with: "An Apple Silicon Mac with 36 GB of memory (that's what I tested; it used nearly all of it). Smaller Macs are untested... check Unsloth's guide for smaller quants." |
| R2 | Med | README.md:14, 59 | Line 14 says teardown "removes everything this project put on your Mac", and line 59 says "Nothing goes global". In fact `hf` goes into `~/.local` (uv tools), OpenCode creates 4 folders in your home on first run (LOG 17:18), and default teardown leaves those plus the HF login. | Line 14: "...removes what this project put on your Mac (add `--global --logout` for the shared bits)". Line 59: "`hf` goes in uv's tool folder in your home, OpenCode inside this folder (`tools/`). OpenCode also makes its own folders in your home the first time it runs." |
| R3 | Low | README.md:111; scripts/chat.sh:12-14 | `PORT=...` is listed as a switch, but chat.sh only warns and then runs OpenCode against config/opencode.json, which says 9931. quick-test.py hard-codes 9931. | README: add "If you change PORT, also change `baseURL` in config/opencode.json (quick-test.py always uses 9931)." |
| R4 | Low | README.md:67 | It says the build is "latest master", but the proven commit is 0a06981 and `LLAMA_REF` exists. | Add: "Something broke on newer master? `LLAMA_REF=0a06981 ./scripts/build-llama.sh` builds the exact commit I used." |
| L1 | Low | logs/codex-1-run.log, codex-2-run.log, build-llama.log | `ls -l` owner columns (`aziz  staff`) survive the sanitizer, because it replaces only `$HOME`. They reveal the username. Email and hostname appear only in tile-*.log, which is git-ignored. | Accept it (the repo already names you), or run `perl -pi -e 's/ user  staff / user  staff /g' logs/*.log`. |
| R5 | Nit | README.md:18 | It says macOS 27.2, but LOG.md:20 says 27.2.1. | Change to "macOS 27.2.1". |
| R6 | Nit | README.md:37 | "~1.5 GB for the tools" is not in the log. tools/ was 930 MB, and that included Codex and Claude Code, which install-tools.sh does not install. | Say "about 1 GB for the tools and the build". |
| R7 | Nit | README.md:5 | "Unsloth had GGUF builds up the same day" is not in LOG.md. | Keep it only if you know it's true, or drop "the same day". |
| S1 | Nit | scripts/teardown.sh:127 | If `$hf_tool` exists but `uv` is missing, `set -e` aborts after the server stops and before any rm. | `command -v uv >/dev/null && uv tool uninstall huggingface-hub \|\| echo 'uv uninstall skipped' >&2` |

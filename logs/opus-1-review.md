# Opus review 1: scripts spec (2026-12-05)

**Verdict: APPROVE WITH FIXES.** F1 and F2 must be fixed before the repo goes public. Everything else can wait.

## What I checked myself (not just Codex's word)
- `bash -n` passes on all 7 scripts. ShellCheck is not installed, so "shellcheck-clean" is **unverified**.
- **start-server.sh**: I ran it in a sandbox copy with a stub `llama-server` that only echoes its arguments. With no overrides it produces exactly the proven 30 tokens, in the proven order. The echoed command matches what the binary receives. `THINKING=off NO_MTP=1 NO_VISION=1` gives the expected set. `QUANT=NOPE` exits 1 with a hint to run download-model.sh.
- **teardown.sh**: I ran a dry run and a real `--yes --logout` in a sandbox, with a fake HOME, stub `uv`/`hf`, and spaces in both the repo and HOME paths, starting from `/`. The dry run deleted nothing. `--yes` removed only the 10 listed targets. It kept LOG.md, logs/, config/, scripts/ and an unrelated `models--other` entry in the HF cache.
- **teardown.sh other safety points:** it never uses sudo; the target list is literal, so there are no glob surprises; `rm -rf --` runs only on checked paths, with parent-symlink checks; it refuses `/`, `$HOME` and the repo itself.
- **Process kill:** it matches with `lsof -c ^llama-server$ -d txt` against this repo's exact binary path, re-checks before each `kill -TERM`, and stops if the server is still alive. It fails closed. Good.
- **No `/Users/<name>` paths in scripts/ or config/.** I found no tokens or keys in the tracked files or the logs.

## Findings
| ID | Sev | file:line | Problem | Exact fix |
|---|---|---|---|---|
| F1 | **High** | scripts/teardown.sh:4,17 | The script never checks that `$repo` is this project. **Reproduced:** invoked through a symlink in another folder (`otherproj/bin/teardown`), it set out to remove `otherproj/models` (my sandbox repro was a dry run). The same thing happens if a reader copies the script into another project's `scripts/`, or links it into `/usr/local/bin` (it would then target `/usr/local/{llama.cpp,models,tools,playground}`). | After line 17, add: `[[ -f $repo/scripts/teardown.sh && -f $repo/config/opencode.json && -f $repo/scripts/start-server.sh ]] \|\| fail "Not the qwen4-on-mac folder: $repo"`. Also resolve the script's real location: `cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.."` (macOS 12.3+ has `readlink -f`). |
| F2 | **High** (public readers) | scripts/teardown.sh:26-27 | It deletes the **global** `~/.config/opencode` and `~/.local/share/opencode` unconditionally. A reader who already uses OpenCode loses their config, session history and `auth.json` (API keys). Same problem with `uv tool uninstall huggingface-hub` for a reader who had `hf` before. This follows the spec, but the spec is wrong for other Macs. | Move the 4 OpenCode dirs and the hf uninstall behind a separate `--global` flag, and add a warning line in the dry run: "These are shared with any other OpenCode/hf use on this Mac". Default teardown then removes only repo-local items plus the Qwen4 HF cache. |
| F3 | Med | scripts/build-llama.sh:7 | `DEVELOPER_DIR=/Library/Developer/CommandLineTools` is forced on every Mac. On a Mac without the CLT (Xcode only), the build breaks. | `if [[ -d /Library/Developer/CommandLineTools/SDKs ]]; then export DEVELOPER_DIR=/Library/Developer/CommandLineTools; fi`, and keep the comment explaining why. |
| F4 | Med | scripts/teardown.sh:109 | `hf auth logout` under `set -e`: if `hf` is missing or logout returns non-zero, the script aborts after stopping the server but **before** removing anything. The result is a half-finished teardown. | `if (( logout )); then if command -v hf >/dev/null; then hf auth logout \|\| echo 'hf logout failed, continuing' >&2; fi; fi` |
| F5 | Med | logs/*.log (codex-1-run.log:7 etc., build-llama-attempt1-failed.log:19, download-attempt1-mmproj-only.log:2) | Absolute paths `~/...` in logs that will be published. They leak the macOS username, not secrets. The 2.3k-line run log also repeats LOG.md in full. | Before publishing: `sed -i '' "s#$HOME#~#g" logs/*.log logs/*.md`, or leave codex-1-run.log out of the repo. |
| F6 | Low | scripts/teardown.sh:23 | It ignores `HF_HOME`/`HF_HUB_CACHE`, so a reader with a custom cache keeps the model. | `hf_cache=${HF_HUB_CACHE:-${HF_HOME:-$user_home/.cache/huggingface}/hub}`. Keep check_target on it. |
| F7 | Low | scripts/start-server.sh:33 | `THINKING=off` drops `--top-k 20 --min-p 0.0`, so llama.cpp falls back to its own defaults (top-k 40, min-p 0.05). Spec-conform, but Qwen's non-thinking settings also use top-k 20 and min-p 0. Any value other than exactly `off` silently means "on". `--reasoning off` is not proven in LOG.md (only that `--reasoning` exists). | Add `--top-k 20 --min-p 0.0` to the off branch. Reject THINKING values other than on/off. Test `--reasoning off` once and log it. |
| F8 | Low | scripts/chat.sh:25-27 | `OPENCODE_CONFIG_CONTENT` for a non-default PORT is extra to the spec, and nobody has tested that OpenCode merges it with OPENCODE_CONFIG. | Test it once with `PORT=9932`, or drop it and print "edit config/opencode.json baseURL". |
| F9 | Low | scripts/start-server.sh:9,31 | PORT and CTX are not validated. chat.sh validates PORT. | Copy chat.sh's `^[0-9]+$` check for both. |
| F10 | Nit | build-llama.sh:8,15, download-model.sh:9,14 | The "MYT" label is hard-coded, so it is wrong on other Macs. The clone is unpinned master, while the proven build is 0a06981. | Use `date '+%H:%M:%S %Z'`. Optionally add `LLAMA_REF=${LLAMA_REF:-}` to check out the proven commit. |

## Are Codex's PASS claims supported?
- **Req 1 and Req 6:** yes. I confirmed both by running the scripts.
- **Req 2 and Req 3:** Codex only inspected these. The code matches the spec, but nothing was run, and F8 is untested.
- **Req 4:** passes as written in the spec, but F1 and F2 are real safety gaps for a public script.
- **Req 5:** overstated. "shellcheck-clean" was not verified because ShellCheck was not installed. Codex's own log says so, but it still marks PASS.

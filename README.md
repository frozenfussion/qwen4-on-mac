# qwen4-on-mac

Running Qwen4 35B on a MacBook Pro with 36 GB of memory... no cloud, no API bill, just the laptop.

Qwen dropped Qwen4-35B-A3B on 4 Dec 2026 and Unsloth had GGUF builds up the same day. I wanted to see if a regular 36 GB MacBook Pro could actually run the thing, chat with it, and use it as a coding agent. Short answer... yes. It's tight on memory, but it works, and it's quicker than I expected.

Everything I did is in here. The scripts, the configs, the full log with every mistake, and a teardown script so you can wipe it all when you're done playing.

## What you get

- llama.cpp built from source, running `llama-server` with Unsloth's UD-Q4_K_XL quant
- A chat page in your browser (llama-server has one built in)
- OpenCode in the terminal, talking to the local model, writing files and running commands
- A teardown script that removes what this project put on your Mac (add `--global --logout` for the shared bits)

## My results

Tested on a MacBook Pro, Apple M3 Pro, 36 GB unified memory, macOS 27.2.1.

| What | Result |
|---|---|
| Download (36 GB) | 23 min at ~21 MB/s |
| Model load | 27 s the first time, 3 s after that |
| Memory | About 30 GB used by the GPU, swap around 0.7 GB. Tight but stable |
| Speed, normal | ~30 tokens/sec, steady |
| Speed, with MTP on | ~37 tok/s on normal text, ~50 tok/s on code |
| Reading a long prompt | 4,357 tokens at ~490 tok/s |
| OpenCode | Wrote a Python file, ran it, reported the right answer. Tool calls just work |

The full numbers are in [`bench/`](bench) and the whole story, minute by minute, is in [`LOG.md`](LOG.md).

## Before you start

You need:

- An Apple Silicon Mac with 36 GB of memory. That's what I tested, and it used nearly all of it. Smaller Macs are untested... check Unsloth's guide for the smaller quants.
- About 40 GB of free disk for the model, plus about 1 GB for the tools and the build.
- Xcode Command Line Tools (`xcode-select --install`), `git` and `cmake`.
- [uv](https://docs.astral.sh/uv/) and Node.js with `npm`.
- A free Hugging Face account. Logged-in downloads are faster and don't hit the anonymous limits.

A word on Homebrew... I tried `brew install hf` and `brew install opencode` first. Both wanted to upgrade a bunch of shared packages (openssl, sqlite, pcre2 and friends). Those upgrades can't be cleanly undone later, so I skipped brew and installed everything locally instead. That's what the scripts do.

## Step by step

### 1. Grab the repo

```bash
git clone https://github.com/frozenfussion/qwen4-on-mac.git
cd qwen4-on-mac
```

### 2. Install the helper tools

```bash
./scripts/install-tools.sh
```

This puts the Hugging Face `hf` tool in uv's tool folder in your home, and OpenCode inside this folder (`tools/`). OpenCode also makes its own folders in your home the first time it runs. No brew, no sudo.

### 3. Build llama.cpp

```bash
./scripts/build-llama.sh
```

Takes about a minute and a half on an M3 Pro. Qwen4 support is brand new, so this builds the latest master instead of using brew or LM Studio, which might not have it yet. Something broke on a newer master? `LLAMA_REF=0a06981 ./scripts/build-llama.sh` builds the exact commit I used.

Heads up... my first build died straight away with `ld: tapi error: malformed file ... unknown architecture arm64e.x1-macos`. My Xcode was 26.2 but the Command Line Tools had the macOS 27.2 SDK, and the old linker can't read the new SDK. The script now uses the Command Line Tools toolchain for the build only, when you have them. No system settings changed.

### 4. Log in to Hugging Face

```bash
export PATH="$HOME/.local/bin:$PATH"
hf auth login
```

Pick the browser login. It gives you a link and a short code. Open the link, type the code, approve. No token pasting.

### 5. Download the model

```bash
./scripts/download-model.sh
```

That's two files for the model (24.7 GB + 11.5 GB) plus the 0.9 GB vision file. The second big file is the "engram", a giant lookup table. It stays on your SSD and gets read when needed, which is the whole reason a 36 GB model fits in 36 GB of memory.

Two gotchas I hit, both already fixed in the script:

- `hf download repo --include "folder/*" "file.gguf"` treats the second name as a filename and quietly ignores your `--include` pattern. So I got the small file and nothing else. Two separate calls fixed it.
- HF's newer Xet download backend just... stalled on me. 150 KB in a minute. Plain curl to the same file did 25 MB/s. The script sets `HF_HUB_DISABLE_XET=1` and it's been smooth since.

Want a smaller quant? Pass its name: `./scripts/download-model.sh UD-IQ4_XS`, then start the server with `QUANT=UD-IQ4_XS`.

### 6. Start the server

```bash
./scripts/start-server.sh
```

Leave this window open. When you see `listening on http://127.0.0.1:9931` you're in business.

What it runs, so you know what's going on:

- Unsloth's flags to keep the engram on the SSD: `--load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU`
- 32K context (`CTX=16384 ./scripts/start-server.sh` if memory gets tight)
- Thinking on, with Qwen's sampling: temp 1.0, top-p 0.95, top-k 20
- MTP speculative decoding: `--spec-type draft-mtp --spec-draft-n-max 2`. The model has its own little draft head built in, and it gave me 1.25x on text and 1.6x on code. Free speed.
- The vision file, so you can drop images into the chat

Switches if you want them: `NO_MTP=1`, `NO_VISION=1`, `THINKING=off`, `PORT=...`, `CTX=...`. If you change `PORT`, also change `baseURL` in `config/opencode.json` (and `quick-test.py` always uses 9931).

### 7. Chat in the browser

Open http://127.0.0.1:9931 in Chrome (or any browser). That's it. llama-server ships its own chat page.

### 8. Chat in OpenCode

In a second terminal window:

```bash
./scripts/chat.sh
```

OpenCode opens with Qwen4 already picked as the model, working inside the `playground/` folder. Ask it to build something. It'll write files and run commands, all on your Mac.

The OpenCode setup is just [`config/opencode.json`](config/opencode.json): a custom provider pointing at `http://127.0.0.1:9931/v1`.

### 9. Quick speed test (optional)

```bash
python3 scripts/quick-test.py "Explain MoE models in two sentences." off
```

Prints the answer and the tokens per second.

## Keep an eye on memory

This thing uses almost all of 36 GB. With it running I had about 9% free and a little swap. It's fine for chatting and coding, but close the heavy stuff (big browsers, Docker, video editors) first. `./scripts/monitor.sh` shows memory pressure and swap every 5 seconds.

## Tear it all down

When you're done:

```bash
./scripts/teardown.sh
```

That's a dry run. It shows what it would remove and how big each thing is, and deletes nothing. Happy with the list? Then:

```bash
./scripts/teardown.sh --yes
```

It stops the server, then removes `llama.cpp/`, `models/`, `tools/`, `playground/` and the Qwen4 files in the Hugging Face cache. It keeps the logs, scripts and configs.

`--global` also removes OpenCode's folders in your home folder and the `hf` tool. Only use that if you never used OpenCode or `hf` before this... they're shared with anything else on your Mac. `--logout` signs you out of Hugging Face.

## How this was built

I don't hand-type this stuff anymore. Claude ran the show in tmux where I could watch every step, Codex (gpt-6.2-astra) wrote the scripts, and Claude Code (Opus) reviewed them. The review caught two real problems in the first teardown script... it could have deleted another project's folders if you copied it somewhere else, and it would have wiped your existing OpenCode settings. Both fixed. It's all in [`LOG.md`](LOG.md) and [`logs/`](logs).

## Sources

- Unsloth's Qwen4 guide: https://unsloth.ai/docs/models/qwen4
- The GGUF files: https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF
- llama.cpp: https://github.com/ggml-org/llama.cpp
- OpenCode providers docs: https://opencode.ai/docs/en/providers/

## License

The scripts and docs here are MIT. The model is Apache 2.0 from Qwen, and the GGUF builds come from Unsloth. Go say thanks to both.

# User-facing scripts, 2026-12-05

Added four executable scripts for starting the server, chatting in OpenCode, installing helpers and previewing or applying teardown. Retired `serve-test.sh` and kept both server run logs. Updated shell error handling in the build and download helpers and made the monitor enter the repo before sampling.

Ran the missing-model check and teardown preview from outside the repo. The preview identified the running project server (PID 33674), listed sizes including 35G for models and 930M for tools, and reported 134 GiB available before and after. A dry run with `--logout` listed the logout action. All 11 cleanup paths had the same inodes or remained absent after that preview.

ShellCheck was unavailable. Verification used syntax checks, source inspection and the permitted dry runs. No install, network request, build, download, server launch, destructive teardown or commit was performed.

| Requirement | Verification | Result |
|---|---|---|
| 1. Start server | All 30 default argument tokens matched the spec in order by static comparison. Checked the override branches and command echo. `QUANT=NOPE` exited 1 and named `scripts/download-model.sh NOPE`. | PASS |
| 2. Chat | Inspected the models endpoint check, local executable and PATH fallback, config path and playground working directory. A custom port also overrides the provider URL at runtime. | PASS |
| 3. Install helpers | Inspected all four prerequisite checks, the conditional uv install and the project-local npm install pinned to OpenCode 1.19.6. | PASS |
| 4. Teardown | Both previews exited 0. Checked the exact target list, sizes, process match and free disk output. Inspected the guarded deletion, uninstall and logout branches. | PASS |
| 5. Shell conventions | `/bin/bash -n` passed for all seven shell scripts and the Terminal launcher. All four new scripts are executable. | PASS |
| 6. Retire test launcher | Confirmed `scripts/serve-test.sh` was removed and both tracked server run logs were present and unchanged. | PASS |

## Fix round 1

`/bin/bash -n` passed for all eight shell scripts and the Terminal launcher. ShellCheck was unavailable. All cleanup and sanitization runs used preview mode. No install, network request, build, download, server launch or commit was performed.

| ID | fixed? | how checked |
|---|---|---|
| F1 | Yes | From `/`, a symlinked teardown preview listed the real repo's targets. A copied script in a foreign folder exited 1 before listing any path. |
| F2 | Yes | Compared exact preview target sets. The default listed four repo directories and two model-cache paths. `--global` added the four OpenCode directories, the uv uninstall and the shared-use warning. `--logout` alone added only the logout action. |
| F3 | Yes | Inspected the SDK-directory guard around the Command Line Tools override. The build script passed syntax checking. |
| F4 | Yes | Inspected the apply branch. It checks for `hf` and handles a nonzero logout with a warning before continuing cleanup. |
| F5 | Yes | The sanitizer preview listed 11 matching files. Tested its literal substitution on standard input with repeated paths and regex punctuation. The sanitizer was never applied to logs or benchmarks. |
| F6 | Yes | Dry runs selected an external cache via `HF_HOME` and gave `HF_HUB_CACHE` precedence when both were set. Root, relative, traversal and symlink-parent cache paths were refused. |
| F7 | Yes | untested. The off branch now specifies top-k 20 and min-p 0.0. Explicit THINKING values must be `on` or `off`. |
| F8 | Yes | untested. For a custom port, chat prints the required `config/opencode.json` baseURL. Removed the inline config override. |
| F9 | Yes | With `QUANT=NOPE`, a nonnumeric PORT and a negative CTX each exited 1 with the corresponding validation message. Defaults reached the expected missing-shard message. |
| F10 | Yes | Checked the build, download and monitor timestamp formats. With `TZ=UTC`, the date format printed UTC. Verified the optional `LLAMA_REF=0a06981` pin against the full commit ID in the local clone. |

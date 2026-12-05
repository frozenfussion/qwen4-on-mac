#!/bin/bash
# Double-click to watch the live Qwen4 work. Ctrl+b then d to leave without stopping anything.
export PATH="/opt/homebrew/bin:$PATH"
if tmux has-session -t qwen4 2>/dev/null; then
  tmux attach -t qwen4
else
  echo "The qwen4 session isn't running right now."
  read -p "Press Enter to close"
fi

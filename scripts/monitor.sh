#!/bin/bash
# Prints memory pressure, swap and the biggest memory users every 5 seconds.
set -uo pipefail  # Keep sampling if an individual reading fails.
cd "$(dirname "$0")/.." || exit 1
while true; do
  clear
  date "+%H:%M:%S %Z"
  echo
  memory_pressure | grep -E "System-wide memory free percentage"
  sysctl -n vm.swapusage | sed 's/^/swap: /'
  echo
  top -l 1 -o mem -n 5 -stats pid,command,mem,cpu | tail -6
  sleep 5
done

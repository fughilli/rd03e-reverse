#!/bin/bash
# Continuously probe the GD32 SWD link via a bounded IDCODE read and write a
# rolling OK/OPEN history to webroot/log.txt (first line = epoch timestamp).
export PATH="/nix/store/zrxjw1m5w2x689znfkpnkpji2r015cas-openssh-10.0p2/bin:$PATH"
SOCK=/var/run/tailscale/tailscaled.sock
HITL=/nix/store/245p0gci0bqblfkanw5x476pha515vw5-hitl-reserve-0.1.0/bin/hitl
LOG=/workspace/.claude/swd-status/webroot/log.txt
hist=()
while true; do
  res=$(timeout 90 tailscale --socket=$SOCK ssh root@100.88.205.48 \
        "$HITL reserve --unit radar-bench --host http://127.0.0.1:8087 --actor agent -- bash /run/hitl/flash-lock/swdpoll.sh" 2>/dev/null)
  if printf '%s' "$res" | grep -q SWDOK; then s=OK
  elif printf '%s' "$res" | grep -q SWDOPEN; then s=OPEN
  else s=OPEN; fi
  hist+=("$s")
  n=${#hist[@]}
  if (( n > 50 )); then hist=("${hist[@]:n-50}"); fi
  { date +%s; printf '%s\n' "${hist[@]}"; } > "$LOG"
  sleep 2
done

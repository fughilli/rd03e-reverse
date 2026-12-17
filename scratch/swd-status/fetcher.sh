#!/bin/bash
# Pull the rig's latest SWD reading (seq + status) and maintain a rolling
# history in webroot/log.txt. The timestamp only advances when a NEW reading
# (changed seq) arrives, so the page can detect a stalled poller.
export PATH="/nix/store/zrxjw1m5w2x689znfkpnkpji2r015cas-openssh-10.0p2/bin:$PATH"
SOCK=/var/run/tailscale/tailscaled.sock
LOG=/workspace/.claude/swd-status/webroot/log.txt
hist=(); last_seq=""; ts=$(date +%s)
while true; do
  line=$(timeout 8 tailscale --socket=$SOCK ssh root@100.88.205.48 \
         'cat /run/hitl-flash/live.txt 2>/dev/null' 2>/dev/null | tail -1)
  seq=${line%% *}; st=${line##* }
  if [ -n "$seq" ] && [ "$seq" != "$last_seq" ]; then
    last_seq=$seq
    case "$st" in SWDOK) h=OK ;; *) h=OPEN ;; esac
    hist+=("$h"); n=${#hist[@]}; (( n > 50 )) && hist=("${hist[@]:n-50}")
    ts=$(date +%s)
  fi
  { echo "$ts"; printf '%s\n' "${hist[@]}"; } > "$LOG"
  sleep 1
done

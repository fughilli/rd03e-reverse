#!/bin/bash
# Hold one HITL reservation and run the fast rig-side SWD loop inside it;
# relaunch whenever it exits (lease end / hiccup).
export PATH="/nix/store/zrxjw1m5w2x689znfkpnkpji2r015cas-openssh-10.0p2/bin:$PATH"
SOCK=/var/run/tailscale/tailscaled.sock
HITL=/nix/store/245p0gci0bqblfkanw5x476pha515vw5-hitl-reserve-0.1.0/bin/hitl
while true; do
  timeout 1500 tailscale --socket=$SOCK ssh root@100.88.205.48 \
    "$HITL reserve --unit radar-bench --host http://127.0.0.1:8087 --actor agent -- bash /run/hitl/flash-lock/swdlive.sh" \
    >/dev/null 2>&1
  sleep 1
done

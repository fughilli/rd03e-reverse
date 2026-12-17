# rd03e-c6-host bridge — flash + verify when rig-radar is back online

Built 2026-11-10 from `/workspace/rd03e-c6-host` @ `//:esp32c6`
(firmware embedded pin `0ea4759`). Rig went offline mid-move to the warehouse;
flash was deferred until it rejoins the tailnet.

## Artifacts (staged here, durable)
- `rd03e-c6-bridge.bundle.tar` — hitl-flash bundle (flash.json + 4 bins)
  - sha256 `5cee389de2ca7dc5f5783fe7c1d3ff0182f1aae8d1271b4130770df037af6078`
- `app.bin` (317360 B, ESP-IDF app, IDF v5.5.4), `bootloader.bin`,
  `partitions.bin`, `boot_app0.bin`, `flash.json`
- Offsets: bootloader@0x0, partitions@0x8000, boot_app0@0xe000, app@0x10000

## Tailnet link (this session)
    SOCK=/tmp/ts/tailscaled.sock
    export PATH="$(cat /tmp/ts/ssh_path.txt)/bin:$PATH"
    tailscale --socket=$SOCK ssh root@rig-radar '...'
(If that /tmp/ts daemon is gone after a restart, the overlay auto-joins the
tailnet on launch when TS_AUTHKEY is set; `tailscale ssh root@rig-radar`.)

## Flash + verify (one shot, when rig is online)
The reservation podman env has esptool + hitl-flash but NOT the rig host FS, so
the bundle is shipped base64-inline into the reservation command:

    HITL=/nix/store/245p0gci0bqblfkanw5x476pha515vw5-hitl-reserve-0.1.0/bin/hitl
    B64=$(base64 -w0 /workspace/.claude/rd03e-c6-host/rd03e-c6-bridge.bundle.tar)
    tailscale --socket=$SOCK ssh root@rig-radar \
      "$HITL reserve --unit radar-bench --host http://127.0.0.1:8087 --actor agent -- \
       bash -c 'echo $B64 | base64 -d > /tmp/b.tar && hitl-flash /tmp/b.tar --monitor'"

Expect: esptool write_flash of the 4 images, hard reset, then hitl-monitor boot
logs. The bridge is a transparent UART<->USB bridge — boot log should show the
Arduino core starting; OT2 presence mirrors to the onboard LED. No NVS/littlefs
deps, so NO --erase-fs needed.

## Post-flash smoke (optional)
Bridge pipes Rd-03E J2 UART (256000 8N1) <-> USB CDC. With the radar wired
(OT1->GPIO5, RX<-GPIO4, OT2->GPIO6, 5V, GND), the C6 USB CDC should emit the
module's report frames (F4 F3 F2 F1 ... F8 F7 F6 F5). Read via hitl-monitor.

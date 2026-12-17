# Agent scratch archive

Working material left by the Claude agent sessions that ran this RE effort
(Nov 9-15, 2026) in the `claude-rd03e` container, preserved as-is from the
repo's gitignored `.claude/` directory. Not curated; expect logs and one-off scripts.

- `dump/vendor_gd32_flash.bin` - SWD read of the stock Ai-Thinker GD32E230 flash (64 KiB).
- `exploration/` - overnight exploration scripts, `findings.md`, range-profile plots.
- `frames_raw.txt` - raw frame capture from the module.
- `radar-workspace/` - built from-source GD32 firmware images (`rd03e-fw-*.bin`) and run logs.
- `rd03e-c6-host/` - built ESP32-C6 bundles (bridge/diag/listen/probe), frame captures,
  range-calibration and radar plots, `FLASH-WHEN-RIG-UP.md`.
- `swd-status/` - the little SWD status poller and its web page.
- `upstream-fix/` - the ExportMmio UTF-8 patch sent to rules_reverse_engineering.

Source for the ESP32-C6 host is at https://github.com/fughilli/rd03e-c6-host; the
GD32E230 build support lives on the `cortex-m23-gd32e230` branch of
https://github.com/fughilli/embedded.

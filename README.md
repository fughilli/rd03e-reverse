# rd03e-reverse

A reverse-engineering harness for the **Ai-Thinker Rd-03E** 24 GHz FMCW radar
module — specifically its **GigaDevice GD32E230K8** host MCU (ARM Cortex-M23),
toward documenting how it configures and reads the undocumented **ICLegend
S3KM111L** radar SoC. See [`docs/re/09-handoff.md`](docs/re/09-handoff.md) for the
objective, hardware, and analysis plan.

## Where it stands (Nov 2026)

The module now runs **our own from-source firmware** on the GD32 and we read
range out of it ourselves. Headline results, all measured on hardware:

- **Signal chain recovered.** The S3KM111L does the radar DSP internally and
  streams ~100-byte frames to the GD32 over **SPI0 slave + DMA** (not I²C result
  registers, and the report frame is `55 55 AA AA <type> <lo> <hi>`, not the
  manual's `F4 F3 F2 F1`). See [`docs/re/05-calibration.md`](docs/re/05-calibration.md).
- **Calibrated distance, better than the vendor's.** We DFT the frame's
  range-profile samples on the GD32 and take the peak (with sub-bin parabolic
  interpolation). It is rock steady where the SoC's own range field is noisy. On
  a corner reflector the coarse fit is `R[m] ≈ 3.2908 − 0.1825·bin` (higher
  bin = closer).
- **Absolute range by stepped frequency.** Reg `0x70` (dev `0x20`) is the VCO
  fine-tune DAC (~3583 Hz/count, locks on a comb of codes). Hopping the carrier
  and tracking the beat phase gives chirp-independent absolute range; the
  firmware can do the hopping itself (`RADAR_RTT v2`).
- **Roadmap** for chirp-parameter experiments and a self-organizing distributed
  coherent radar: [`docs/re/06-capabilities-and-roadmap.md`](docs/re/06-capabilities-and-roadmap.md).
  The raw overnight log is [`docs/re/overnight-findings.md`](docs/re/overnight-findings.md).

| Range profile | Range calibration | Distance fit |
| --- | --- | --- |
| ![range profile](scratch/exploration/range_profile.svg) | ![range calibration](scratch/rd03e-c6-host/range_calibration.svg) | ![distance fit](scratch/rd03e-c6-host/distance_fit.svg) |

## Layout

- `docs/re/` — register map, architecture, calibration, roadmap (start here).
- `firmware/` — from-source GD32E230 firmware in dependency-free Rust, its own
  Bazel module (`cd firmware && bazel build //:rd03e_fw_bin`).
- `tools/radar-workspace/` — the live **web workspace**: `swd_agent.py` runs on
  the HITL rig and streams frames over SWD/RTT; `bridge_server.py` relays them
  over WebSocket to `web/`, which shows raw beat samples, the range-profile FFT, a
  range–time waterfall, slow-time phase (micro-motion/breathing), a stepped-
  frequency absolute-range tracker, and lets you write S3KM111L FMCW config
  registers live.
- `tools/ld2450-workspace/` — a similar non-invasive harness for the HLK-LD2450.
- `rig/` — NixOS config for `rig-radar`, the Pi 3B+ HITL bench (ESP32-C6 UART tap +
  RP2350 SWD probe on the GD32).
- `ghidra/`, `targets/`, `tools/*.py` — the static-analysis harness (below).
- `scratch/` — unedited working material from the agent sessions: the stock
  vendor flash dump, frame captures, built firmware images, plots and logs. See
  [`scratch/README.md`](scratch/README.md).

## Related repos

- [`fughilli/rd03e-c6-host`](https://github.com/fughilli/rd03e-c6-host) — ESP32-C6
  firmware that bridges the Rd-03E's J2 UART to USB, plus diag/listen/probe tools.
- [`fughilli/rp2350-swd-probe`](https://github.com/fughilli/rp2350-swd-probe) — turns
  a Pico 2 into the CMSIS-DAP SWD probe used on the GD32.
- [`fughilli/embedded`](https://github.com/fughilli/embedded) — shared Bazel
  toolchains, including the Cortex-M23 / GD32E230 support the firmware builds with.
- [`fughilli/rules_reverse_engineering`](https://github.com/fughilli/rules_reverse_engineering)
  and [`fughilli/sbc-deploy`](https://github.com/fughilli/sbc-deploy) — the Ghidra
  tooling and the SBC deploy tooling behind `rig/`.

## Static-analysis harness

The generic Ghidra tooling + objdump scanners live in
[`rules_reverse_engineering`](https://github.com/fughilli/rules_reverse_engineering)
(pinned in `MODULE.bazel`); this repo adds only the Rd-03E specifics:

- `flake.nix` — ARM Cortex-M binutils (`arm-none-eabi-objdump`/`nm`/`readelf`) for
  disassembling the GD32E230 (ARMv8-M Baseline / Thumb) images, plus Ghidra
  re-exported from `rules_reverse_engineering`.
- `targets/` — `fetch.sh` pulls the vendor firmware builds 2268 (ranging) and
  2269 (gesture) from Ai-Thinker. **Proprietary and gitignored — never committed.**
- `ghidra/` — `analyze_fw` imports a whole firmware *image* at a fixed base with
  the Cortex-M language + GD32 memory map (the generic `analyze_lib` is for `.a`
  archives, which these downloads are not).
- `docs/re/` — the reconstructed register map and analysis notes.

## Quick start

```sh
./targets/fetch.sh                       # fetch the vendor .hex images (gitignored)

# Headless analysis of build 2268: import (ARM Cortex-M) -> GD32 memory map +
# reset vector -> auto-analyze -> export MMIO accesses + decompile all functions.
bazel run //ghidra:analyze_fw -- targets/rd03e/2268_XenP102RM01.hex out/fw2268

# Same for 2269; then diff the two to separate shared radar init from app logic.
bazel run //ghidra:analyze_fw -- targets/rd03e/2269_XenG102ST.hex out/fw2269

# Interactive Ghidra + ARM binutils shell (from rules_reverse_engineering):
bazel run @rules_reverse_engineering//ghidra:shell
```

Outputs land in `out/<name>/`: `mmio_accesses.csv` (the raw register-access
evidence over the GD32 peripheral window `0x40000000`–`0x48010000`) and
`decomp/` (one `.c` per function).

> **objdump scanners & ARM:** `rules_reverse_engineering//tools:mmio_scan` and
> `xref_callers` are RISC-V-flavored (mnemonics, and they read objdump's
> reconstructed-address comments). On Cortex-M, MMIO addresses come from literal
> pools, so Ghidra's `ExportMmio.py` (constant propagation) is the authoritative
> MMIO path here; `safety_scan` over `out/*/decomp` is architecture-agnostic.

## Requirements

- Bazel (via [bazelisk](https://github.com/bazelbuild/bazelisk); see `.bazelversion`).
- `nix` with flakes, for the Ghidra/toolchain run targets. `bazel build //...`
  stays evaluable without it. In claude-container, Nix is installed by
  `.claude-container-overlay/Dockerfile` — **relaunch the container** for it to
  take effect, then `nix flake lock` once to pin `flake.lock`.

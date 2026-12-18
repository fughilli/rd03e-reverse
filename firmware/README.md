# rd03e-fw — from-source GD32E230 firmware

A reverse-engineered, from-source firmware for the Rd-03E's **GD32E230K8**
(Cortex-M23) host MCU. The goal is to drive the **S3KM111L** radar SoC with our
own code so new radar algorithms can run on the module. It mirrors the hardware
bring-up recovered in [`../docs/re/`](../docs/re/).

## Status

| Layer | State |
| --- | --- |
All of this is verified on hardware (HITL rig, Nov 2026).

| Layer | State |
| --- | --- |
| Clocks / peripheral enables (`rcu`) | IRC8M → PLL → 72 MHz, register values read from the running vendor firmware over SWD |
| Pin mux (`gpio`) — I2C0 PB6/7, SPI0 PA4/5/7 | RE-confirmed pins |
| I2C0 master, S3KM111L control (`i2c`, `s3km111l`) | transaction flow ported from vendor `FUN_08004410`; **80-register boot table extracted & baked in**; SoC ACKs and reads back the table |
| SPI0 + DMA data path (`datapath`) | SPI0 **slave** + DMA CH1 circular receive of the SoC's ~100-byte frames (the SoC is the SPI master) |
| Range (`dsp`) | our own fixed-point DFT of each frame's 43 range-profile samples + sub-bin parabolic interpolation; calibrated bin → metres (`../docs/re/05-calibration.md`) |
| Carrier hopping (`main`, `rtt`) | firmware steps the VCO fine-tune DAC (reg `0x70`) and tags each frame, for stepped-frequency absolute range (`RADAR_RTT v2`) |
| Frame streaming (`rtt`) | lossless RTT-style RAM ring drained over SWD, plus a host → device command mailbox; feeds `../tools/radar-workspace` |
| UART protocol (`protocol`, `usart`) | USART1 256000 8N1 (vendor divisor 281); reports in the vendor's `55 55 AA AA <type> <lo> <hi>` format |

The SoC still does the radar front end (chirp generation, mixing, ADC); we
configure it over I²C and do the range processing on the GD32. Findings and
next steps: `../docs/re/05-calibration.md` and
`../docs/re/06-capabilities-and-roadmap.md`.

The firmware is **dependency-free**: the Cortex-M23 runtime (vector table, reset
handler, panic handler, delay) lives in [`src/rt.rs`](src/rt.rs) and the memory
map in [`link.x`](link.x), so it links against prebuilt `core` alone — no
`cortex-m` / `cortex-m-rt` / `panic-halt`. That is what lets Bazel build it with
[`fughilli/embedded`](https://github.com/fughilli/embedded) and nothing else.

## Build — Bazel (primary)

This directory is a standalone bzlmod module; the GD32E230 (Cortex-M23) board
platform, arm-none-eabi cc_toolchain, and `thumbv8m.base` Rust toolchain all come
from `@firmware` (fughilli/embedded):

```sh
bazel build //:rd03e_fw_bin        # -> bazel-bin/rd03e_fw_bin.bin  (raw flash image)
bazel build //:rd03e_fw            # the ELF, if you want symbols
```

## Build — cargo (also works)

Cortex-M23 target is `thumbv8m.base-none-eabi`:

```sh
rustup target add thumbv8m.base-none-eabi
cargo build --release
# -> target/thumbv8m.base-none-eabi/release/rd03e-fw  (ELF)
cargo objcopy --release -- -O binary rd03e-fw.bin     # raw image; needs cargo-binutils
```

## Flash (SWD, J3 header)

J3 = 3V3 / CLK (SWCLK) / DIO (SWDIO) / GND, per `../docs/re/09-handoff.md`.
With a J-Link or CMSIS-DAP probe and [probe-rs](https://probe.rs):

```sh
cargo install probe-rs-tools
probe-rs run --chip GD32E230K8 target/thumbv8m.base-none-eabi/release/rd03e-fw
```

(Uncomment the `runner` line in `.cargo/config.toml` to make `cargo run` flash.)

> Check that read protection is off before overwriting the vendor image, and
> keep a dump of the original firmware first (`../docs/re/09-handoff.md`).

## Layout

```
src/pac.rs        raw GD32E230 register map (only the RE'd peripherals)
src/rcu.rs        clock + peripheral-enable bring-up
src/gpio.rs       alternate-function pin mux
src/i2c.rs        I2C0 master (ported vendor transaction flow)
src/s3km111l.rs   radar driver: read/write reg + table replay (dev 0x40/0x44)
src/datapath.rs   SPI0 slave + DMA CH1 radar-frame stream from the SoC
src/dsp.rs        fixed-point DFT range finder + sub-bin interpolation
src/rtt.rs        RAM ring + command mailbox for SWD streaming
src/protocol.rs   Ai-Thinker UART framing (reports + config commands)
src/usart.rs      USART1 host UART
src/rt.rs         in-crate Cortex-M23 runtime (vectors, reset, panic, delay)
src/main.rs       bring-up in the vendor's order, then frame → range → report loop
link.x            self-contained linker script (vector placement + memory map)
BUILD.bazel       rust_binary + firmware_binary(board = "gd32e230")
MODULE.bazel      bzlmod: pins @firmware + registers the thumbv8m.base toolchain
```

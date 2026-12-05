# suniv Bootloader Workspace Profiles

[简体中文](README.zh-CN.md) | English

Workspace integration profiles for the generic
[`suniv-bootloader`](https://github.com/Evlers/suniv-bootloader). They live
outside both the bootloader repository and the Zephyr adapter module.

## Profiles

| Profile | SoC | DRAM | Console | SPI NOR |
| --- | --- | --- | --- | --- |
| [`mangopi_r3`](mangopi_r3/) | F1C200s | 64 MiB | UART1 PA2/PA3 | SPI0 PC0-PC3 |
| [`lichee_nano`](lichee_nano/) | F1C100s | 32 MiB | UART0 PE0/PE1 | SPI0 PC0-PC3 |
| [`evlers_reel`](evlers_reel/) | F1C100s | 32 MiB | UART2 PE7 (TX) / PE8 (RX) | SPI0 PC0-PC3 |

Each profile directory contains:

- `defconfig`: fixed `0x100000` application layout, container image,
  `0x80000000` load address;
- `board.json`: clock, DRAM, console and SPI NOR pin configuration.

`defconfig` and `board.json` form one profile. Relative paths in the defconfig
are resolved from the profile directory first, then from the command execution
directory, then from the top-level project directory. The profile can move as
a unit without editing its contents.

## Build

From the workspace root:

```sh
BOARD=evlers_reel    # or mangopi_r3 / lichee_nano
cmake -S suniv-bootloader -B suniv-bootloader/build-$BOARD \
    -DBOOTLOADER_DEFCONFIG=meta/bootloader/$BOARD/defconfig
cmake --build suniv-bootloader/build-$BOARD -j8
```

The output is `suniv-bootloader/build-$BOARD/bootloader.bin`.

## Package and flash

Build the application first, package it as a container, then write the
bootloader and container. The board must be in FEL:

```sh
python3 suniv-bootloader/tools/mkcontainer.py \
    --input  <app>/zephyr/zephyr.bin \
    --output <app>/zephyr/zephyr.img \
    --load 0x80000000 --entry 0x80000000

xfel spinor write 0x00000000 suniv-bootloader/build-$BOARD/bootloader.bin
xfel spinor write 0x00100000 <app>/zephyr/zephyr.img
xfel reset
```

Flash layout:

| Offset | Content |
| --- | --- |
| `0x000000` | bootloader |
| `0x100000` | application image or container |
| `0x900000` | LittleFS storage |

The console is selected by the profile: MangoPi R3 uses UART1 PA2/PA3,
Lichee Nano uses UART0 PE0/PE1, and Evlers Reel uses UART2 PE7 (TX) / PE8 (RX),
all at 115200. To return to FEL from the Zephyr shell, run `fel`.

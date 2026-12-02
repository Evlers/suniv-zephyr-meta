# MangoPi R3 Bootloader Profile

[简体中文](README.zh-CN.md) | English

This directory is the workspace integration profile for the generic
[`suniv-bootloader`](https://github.com/Evlers/suniv-bootloader). It is
intentionally outside both the bootloader repository and the Zephyr adapter
module:

- `defconfig`: fixed `0x100000` application layout, container image,
  `0x80000000` load address;
- `board.json`: MangoPi R3 board profile (UART1 PA2/PA3, SPI0 PC0-PC3).

`defconfig` and `board.json` form one profile. Relative paths in the defconfig
are resolved from this directory first, then from the command execution
directory, then from the top-level project directory. The profile can therefore
move as a unit without editing its contents.

## Build

From the workspace root:

```sh
cmake -S suniv-bootloader -B suniv-bootloader/build-zephyr \
    -DBOOTLOADER_DEFCONFIG=meta/bootloader/mangopi_r3/defconfig
cmake --build suniv-bootloader/build-zephyr
```

The output is `suniv-bootloader/build-zephyr/bootloader.bin`.

## Package and flash

From the workspace root:

```sh
python3 suniv-bootloader/tools/mkcontainer.py --input <app>/zephyr/zephyr.bin \
    --output <app>/zephyr/zephyr.img --load 0x80000000 --entry 0x80000000

xfel spinor write 0x00000000 suniv-bootloader/build-zephyr/bootloader.bin
xfel spinor write 0x00100000 <app>/zephyr/zephyr.img
```

The application is loaded from `0x00100000` by the bootloader; Zephyr storage
starts at `0x900000`.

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

All three profiles leave `CONFIG_BOOT_USING_WATCHDOG=n`. The standard
examples do not feed a boot watchdog or acknowledge boot attempts. When
upgrading a board that counts unconfirmed boots, replace that Bootloader
before installing a standard application. Build both images in fresh
output directories.

## Build

[Activate the virtual environment](../README.md#create-and-activate-the-virtual-environment)
and [load the workspace environment](../README.md#load-the-workspace-environment).
Run the commands from the workspace root. The example uses MangoPi R3. When
changing boards, select the same board for the application and Bootloader.

Configure on Linux with the default Unix Makefiles generator.

```sh
cmake -S suniv-bootloader -B build/bootloader-mangopi_r3 "-DBOOTLOADER_DEFCONFIG=$PWD/meta/bootloader/mangopi_r3/defconfig"
```

Configure on Windows with Ninja.

```powershell
cmake -G Ninja -S suniv-bootloader -B build/bootloader-mangopi_r3 "-DBOOTLOADER_DEFCONFIG=$PWD/meta/bootloader/mangopi_r3/defconfig"
```

Build with the configured generator.

```sh
cmake --build build/bootloader-mangopi_r3
```

The output is `build/bootloader-mangopi_r3/bootloader.bin`.

## Connect in FEL mode

Add `xfel` to `PATH`. On Windows, use `suniv-bootloader/tools/sunxi/xfel.exe`
with its DLLs alongside it.

During first-time setup on Windows, you can install the FEL WinUSB driver
with Zadig before connecting the board.

1. Run `suniv-bootloader/tools/sunxi/zadig-2.9.exe` and select
   **Device → Create New Device**.
2. Enter `Allwinner FEL Device` as the device name. In **USB ID**, enter `1F3A`
   in the first field and `EFE8` in the second. Leave the third field blank.
3. Select **WinUSB** and click **Install Driver**.

Put the board into FEL mode and connect its USB OTG port to the computer.
Run the following command to verify that XFEL can read the SoC ID.

```sh
xfel version
```

## Run from RAM

First [build the application](../README.md#building-examples). These commands
write only to DDR on the MangoPi R3.

```sh
xfel ddr
xfel write 0x80000000 build/minimal/zephyr/zephyr.bin
xfel exec 0x80000000
```

## Flash SPI NOR

Confirm the board is in FEL mode. If Zephyr is running, enter `fel` in its shell
to return to FEL. Package the application, then run each flash command in order.
`xfel spinor write` erases the affected region. Stop if a command fails.

```sh
python suniv-bootloader/tools/mkcontainer.py --input build/minimal/zephyr/zephyr.bin --output build/minimal/zephyr/zephyr.img --load 0x80000000 --entry 0x80000000
xfel spinor write 0x00000000 build/bootloader-mangopi_r3/bootloader.bin
xfel spinor write 0x00100000 build/minimal/zephyr/zephyr.img
xfel reset
```

| Flash offset | Content |
| --- | --- |
| `0x000000` | Bootloader |
| `0x100000` | Application container |
| `0x900000` | LittleFS storage |

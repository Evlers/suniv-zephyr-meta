# Allwinner suniv Zephyr Workspace

[简体中文](README.zh-CN.md) | English

This workspace provides Zephyr 4.5 support, examples and debug records for the
Allwinner suniv family (F1C100s / F1C200s, ARM926EJ-S).

The workspace follows west's T3 topology: the workspace root is not a git
repository; this `meta/` directory is the west manifest repository.

## Layout

```text
suniv-zephyr-workspace/
├── .venv/                     # Python/west environment
├── .west/                     # west init
├── meta/                      # this repository
│   ├── west.yml               # Zephyr, adapter, examples, components, bootloader and modules
│   ├── env.sh                 # ZEPHYR_BASE / ZEPHYR_EXTRA_MODULES / ZEPHYR_TOOLCHAIN_VARIANT
│   ├── bootloader/            # board profiles
│   │   ├── README.md          # build/flash guide
│   │   ├── mangopi_r3/        # defconfig + board.json
│   │   ├── lichee_nano/       # defconfig + board.json
│   │   └── evlers_reel/       # defconfig + board.json
│   └── README.md
│
├── zephyr/                    # west project: Zephyr v4.5.0 + ARM9 patches
├── modules/                   # west project: imported modules
├── zephyr-suniv/              # west project: adapter
├── zephyr-components/         # west project: off-SoC component drivers
├── zephyr-suniv-examples/     # west project: examples
└── suniv-bootloader/          # west project: bootloader
```

The adapter, component and examples repositories describe only their own
contents.

## Repositories

- Adapter: [zephyr-suniv](../zephyr-suniv/README.md)
  - SoCs: `soc/allwinner/suniv/`
  - Boards: `boards/allwinner/`
  - Drivers, devicetree bindings, ARM9 patches
- Components: [zephyr-components](../zephyr-components/README.md)
  - Reusable drivers for off-SoC components: panels, touch, PMIC, audio, sensors
  - Devicetree bindings and vendor prefixes
- Examples: [zephyr-suniv-examples](../zephyr-suniv-examples/README.md)
  - Driver examples: `drivers/`
  - Application examples: `applications/`
- Bootloader: [suniv-bootloader](https://github.com/Evlers/suniv-bootloader)
  - Generic F1C100s/F1C200s bootloader
  - Workspace profiles: [bootloader/README.md](bootloader/README.md)

## Environment setup

Requirements: git, Python 3, west, an ARM GNU `arm-none-eabi` toolchain, and
`xfel` for FEL loading.

To create a new workspace, create the topdir and the virtual environment inside
it:

```sh
mkdir suniv-zephyr-workspace
cd suniv-zephyr-workspace

python3 -m venv .venv
. .venv/bin/activate
pip install west

west init -m https://github.com/Evlers/suniv-zephyr-meta .
west update
pip install -r zephyr/scripts/requirements.txt
```

Apply the ARM9 patch series on first use or after changing the Zephyr version:

```sh
west update
zephyr-suniv/patches/arm9/apply.sh "$PWD/zephyr"
```

Revert them with:

```sh
zephyr-suniv/patches/arm9/apply.sh "$PWD/zephyr" revert
```

### Activate

After setup, activate the environment in every new shell:

```sh
source meta/env.sh
```

`env.sh` sets:

- `ZEPHYR_BASE=<workspace>/zephyr`
- `SUNIV_MODULE_DIR=<workspace>/zephyr-suniv`
- `COMPONENTS_MODULE_DIR=<workspace>/zephyr-components`
- `SUNIV_EXAMPLES_DIR=<workspace>/zephyr-suniv-examples`
- `ZEPHYR_EXTRA_MODULES=<workspace>/zephyr-suniv;<workspace>/zephyr-components`
- `PATH` with `<workspace>/.venv/bin`
- the cross-compilation toolchain

Set the ARM toolchain before sourcing it if the default path is not used:

```sh
export ZEPHYR_TOOLCHAIN_VARIANT=cross-compile
export CROSS_COMPILE=/path/to/gcc-arm-none-eabi/bin/arm-none-eabi-
source meta/env.sh
```

## Modules

`meta/west.yml` is the single source of truth. The imported Zephyr manifest is
filtered with `name-allowlist`:

| Module | Used by |
| --- | --- |
| `picolibc` | all current samples |
| `littlefs` | the LittleFS sample/configuration |

`picolibc` and `littlefs` come from the filtered Zephyr manifest;
`zephyr-components` is an explicit project pinned in `meta/west.yml`.
`zephyr-components` provides reusable drivers for components outside the SoC.
Add a Zephyr-provided module by appending its project name to the allowlist and
running `west update`. List all projects with:

```sh
west list -f '{name} {path}'
```

## Building examples

Each example uses its own build directory. Run the commands from the workspace
root:

```sh
source meta/env.sh
west build -b mangopi_r3 \
    -d zephyr-suniv-examples/build/spi_nor \
    zephyr-suniv-examples/drivers/spi_nor
```

Build output goes to `zephyr-suniv-examples/build/<sample>/`.

| Example | Build directory (`-d`) | Source path |
| --- | --- | --- |
| Driver: SPI NOR | `zephyr-suniv-examples/build/spi_nor` | `zephyr-suniv-examples/drivers/spi_nor` |
| Driver: DMA | `zephyr-suniv-examples/build/dma` | `zephyr-suniv-examples/drivers/dma` |
| Driver: GPIO | `zephyr-suniv-examples/build/gpio` | `zephyr-suniv-examples/drivers/gpio` |
| Driver: SD/MMC | `zephyr-suniv-examples/build/mmc` | `zephyr-suniv-examples/drivers/mmc` |
| Driver: counter | `zephyr-suniv-examples/build/counter` | `zephyr-suniv-examples/drivers/counter` |
| Driver: PWM | `zephyr-suniv-examples/build/evlers-reel-pwm` | `zephyr-suniv-examples/drivers/pwm` |
| Driver: RGB display | `zephyr-suniv-examples/build/evlers-reel-display` | `zephyr-suniv-examples/drivers/display` |
| Application: minimal | `zephyr-suniv-examples/build/minimal` | `zephyr-suniv-examples/applications/minimal` |
| Application: LittleFS | `zephyr-suniv-examples/build/littlefs` | `zephyr-suniv-examples/applications/littlefs` |
| Application: audio | `zephyr-suniv-examples/build/evlers-reel-audio` | `zephyr-suniv-examples/applications/audio` |

## Flashing

Run the commands below from the workspace root. Connect the board's FEL USB
device to the host; `xfel version` must enumerate it:

```sh
xfel version
```

### RAM run

This is the normal development path; it writes DDR only, not SPI NOR:

```sh
xfel ddr f1c200s
xfel write 0x80000000 zephyr-suniv-examples/build/spi_nor/zephyr/zephyr.bin
xfel exec 0x80000000
```

The console depends on the board: MangoPi R3 uses UART1 on PA2/PA3, while
Lichee Nano uses UART0 on PE0/PE1. Connect it at 115200 (for example
`/dev/ttyUSB0` or `/dev/ttyACM0`).

### SPI NOR boot

The bootloader layout is:

| Offset | Content |
| --- | --- |
| `0x000000` | bootloader |
| `0x100000` | application image or container |
| `0x900000` | LittleFS storage |

Build the bootloader with the target board profile (`mangopi_r3`,
`lichee_nano` or `evlers_reel`), package a Zephyr image as a container, then
write both. The board must be in FEL:

```sh
BOARD=evlers_reel  # or mangopi_r3 / lichee_nano
cmake -S suniv-bootloader -B suniv-bootloader/build-$BOARD \
    -DBOOTLOADER_DEFCONFIG=meta/bootloader/$BOARD/defconfig
cmake --build suniv-bootloader/build-$BOARD -j8

python3 suniv-bootloader/tools/mkcontainer.py \
    --input zephyr-suniv-examples/build/spi_nor/zephyr/zephyr.bin \
    --output zephyr-suniv-examples/build/spi_nor/app.img \
    --load 0x80000000 --entry 0x80000000

xfel spinor write 0x00000000 suniv-bootloader/build-$BOARD/bootloader.bin
xfel spinor write 0x00100000 zephyr-suniv-examples/build/spi_nor/app.img
xfel reset
```

`xfel spinor write` erases as needed. To return to FEL from the Zephyr shell,
run `fel`; `kernel reboot cold` is only a normal reboot when a bootable image
exists.

## Test records

- Per-example method, serial logs and results:
  each example's `README.md` under `zephyr-suniv-examples/...`;
- Cross-example bring-up, MMU/cache and PLL notes are kept in the workspace
  outside this repository;
- Adapter status and driver support matrix:
  `zephyr-suniv/README.md`.

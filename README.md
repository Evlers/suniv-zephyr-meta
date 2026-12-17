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
│   ├── west.yml               # Zephyr, adapter, examples, device drivers, components, bootloader and modules
│   ├── env.sh                 # ZEPHYR_BASE / ZEPHYR_EXTRA_MODULES / ZEPHYR_TOOLCHAIN_VARIANT
│   ├── env.ps1                # Windows PowerShell environment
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
├── zephyr-device-drivers/     # west project: off-SoC device drivers
├── zephyr-components/         # west project: libraries, protocols and tools
├── zephyr-suniv-examples/     # west project: examples
└── suniv-bootloader/          # west project: bootloader
```

The adapter, device-driver, component and examples repositories describe only
their own contents.

## Repositories

- Adapter: [zephyr-suniv](https://github.com/Evlers/zephyr-suniv)
  - SoCs: `soc/allwinner/suniv/`
  - Boards: `boards/allwinner/`
  - Drivers, devicetree bindings, ARM9 patches
- Device drivers: [zephyr-device-drivers](https://github.com/Evlers/zephyr-device-drivers)
  - Reusable drivers for off-SoC components: panels, touch, PMIC, audio, sensors
  - Devicetree bindings and vendor prefixes
- Components: [zephyr-components](https://github.com/Evlers/zephyr-components)
  - Reusable non-driver software components: libraries, protocol stacks and host tools
  - `tools/` is host-side only and not part of the firmware build
- Examples: [zephyr-suniv-examples](https://github.com/Evlers/zephyr-suniv-examples)
  - Driver examples: `drivers/`
  - Application examples: `applications/`
- Bootloader: [suniv-bootloader](https://github.com/Evlers/suniv-bootloader)
  - Generic F1C100s/F1C200s bootloader
  - Workspace profiles: [bootloader/README.md](bootloader/README.md)

## Environment setup

Install Git, Ninja, and an Arm GNU `arm-none-eabi` toolchain. The minimum
Python and CMake versions follow the Zephyr version pinned in [west.yml](west.yml).
Zephyr v4.5.0 requires Python 3.12 and CMake 3.28.0 or newer.
FEL loading also requires `xfel`.

### Create and activate the virtual environment

For a new workspace, create the directory and then create `.venv`. In an
existing workspace, create `.venv` from its root or activate it if it already
exists for your host.

```sh
mkdir suniv-zephyr-workspace
cd suniv-zephyr-workspace
python -m venv .venv
```

If your system only provides `python3`, use `python3 -m venv .venv`.

Linux

```sh
. .venv/bin/activate
```

Windows PowerShell

```powershell
. .\.venv\Scripts\Activate.ps1
```

If PowerShell blocks scripts and local policy allows the change,
run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` in the
current session, then retry.

### Initialize and install dependencies

Initialize west and fetch the repositories for a new workspace. If the
repositories are already present, skip to installing the build dependencies.

```sh
pip install west
west init -m https://github.com/Evlers/suniv-zephyr-meta .
west update
```

Install the build dependencies:

```sh
pip install -r zephyr/scripts/requirements-base.txt -r suniv-bootloader/tools/kconfig/requirements.txt
```

### Load the workspace environment

After setup, load the appropriate script in each new terminal to configure the
Zephyr paths and cross-toolchain. Run the following commands from the workspace
root.

Linux

```sh
source meta/env.sh
```

Windows PowerShell

```powershell
& .\meta\env.ps1
```

On Windows, the script looks for Arm GCC on `PATH`. To select a toolchain,
set the prefix before loading the environment. Use
`export CROSS_COMPILE=/path/to/bin/arm-none-eabi-` on Linux or
`$env:CROSS_COMPILE = 'C:/Arm Toolchain/bin/arm-none-eabi-'` in PowerShell.

### Apply the patches

Apply every patch series before the first build:

```sh
python zephyr-suniv/patches/apply.py
```

To revert the patches in the workspace's `zephyr/` checkout, pass the directory
and `revert` explicitly:

```sh
python zephyr-suniv/patches/apply.py zephyr revert
```

## Modules

`meta/west.yml` is the single source of truth. The imported Zephyr manifest is
filtered with `name-allowlist`:

| Module | Used by |
| --- | --- |
| `picolibc` | all current samples |
| `littlefs` | the LittleFS sample/configuration |
| `fatfs` | FAT volumes for USB mass storage in the Evlers Reel diagnostics |
| `nanopb` | RPC serialization for the esp-hosted example |
| `mbedtls` | crypto module used by the Zephyr Wi-Fi stack |
| `tf-psa-crypto` | PSA crypto module used by the Zephyr Wi-Fi stack |

`picolibc`, `littlefs` and `fatfs` come from the filtered Zephyr manifest;
`zephyr-device-drivers`, `zephyr-components`, `nanopb`, `mbedtls` and
`tf-psa-crypto` are explicit projects pinned in `meta/west.yml`.
`zephyr-device-drivers` provides reusable drivers for components outside the
SoC; `zephyr-components` provides reusable libraries, protocol stacks and
host-side tools.
Add a Zephyr-provided module by appending its project name to the allowlist and
running `west update`. List all projects with:

```sh
west list -f '{name} {path}'
```

## Building examples

After loading the workspace environment, build the minimal application for
MangoPi R3 from the workspace root:

```sh
west build -b mangopi_r3 -d build/minimal zephyr-suniv-examples/applications/minimal
```

When switching examples, change both `-d` and the source path. If hosts share a
checkout, use a separate build directory per host. Each example's README has its
build command and source path; the full list is in
[zephyr-suniv-examples](https://github.com/Evlers/zephyr-suniv-examples).

## Flashing

See [Bootloader build, FEL RAM loading, and SPI NOR flashing](bootloader/README.md).

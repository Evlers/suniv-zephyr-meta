# Allwinner suniv Zephyr 工作区

[English](README.md) | 简体中文

本工作区用于 Allwinner suniv 系列（F1C100s / F1C200s，ARM926EJ-S）的
Zephyr 4.5 适配、示例和调试记录。

工作区采用 west T3 拓扑：workspace 根目录不是 git 仓库；本仓库所在的
`meta/` 目录是 west manifest repository。

## 目录

```text
suniv-zephyr-workspace/
├── .venv/                     # Python/west 环境
├── .west/                     # west init 生成
├── meta/                      # 本仓库
│   ├── west.yml               # Zephyr、适配仓库、示例仓库、组件仓库、bootloader 和模块
│   ├── env.sh                 # ZEPHYR_BASE / ZEPHYR_EXTRA_MODULES / ZEPHYR_TOOLCHAIN_VARIANT
│   ├── bootloader/            # 板级 profile
│   │   ├── README.md          # 构建/烧录说明
│   │   ├── mangopi_r3/        # defconfig + board.json
│   │   ├── lichee_nano/       # defconfig + board.json
│   │   └── evlers_reel/       # defconfig + board.json
│   └── README.md
│
├── zephyr/                    # west project：Zephyr v4.5.0 + ARM9 补丁
├── modules/                   # west project：导入模块
├── zephyr-suniv/              # west project：适配仓库
├── zephyr-components/         # west project：SoC 外部器件驱动
├── zephyr-suniv-examples/     # west project：示例仓库
└── suniv-bootloader/          # west project：bootloader
```

适配仓库、组件仓库和示例仓库的 README 只描述各自仓库内容。

## 仓库

- 适配仓库：[zephyr-suniv](../zephyr-suniv/README.md)
  - SoC：`soc/allwinner/suniv/`
  - 板级：`boards/allwinner/`
  - 驱动、devicetree binding、ARM9 补丁
- 组件仓库：[zephyr-components](../zephyr-components/README.md)
  - SoC 外部器件驱动：面板、触摸、PMIC、音频、传感器
  - devicetree binding 和 vendor prefix
- 示例仓库：[zephyr-suniv-examples](../zephyr-suniv-examples/README.md)
  - 驱动示例：`drivers/`
  - 应用示例：`applications/`
- Bootloader：[suniv-bootloader](https://github.com/Evlers/suniv-bootloader)
  - 通用 F1C100s/F1C200s bootloader
  - 工作区 profile：[bootloader/README.md](bootloader/README.md)

## 环境搭建

需要 git、Python 3、west、ARM GNU `arm-none-eabi` 工具链；使用 FEL 时还需要
`xfel`。

从零创建工作区时，先创建顶层目录，再在目录内创建虚拟环境：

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

首次使用或切换 Zephyr 版本后应用 ARM9 补丁：

```sh
west update
zephyr-suniv/patches/arm9/apply.sh "$PWD/zephyr"
```

撤销补丁：

```sh
zephyr-suniv/patches/arm9/apply.sh "$PWD/zephyr" revert
```

### 激活环境

环境搭建完成后，在每个新 shell 中激活：

```sh
source meta/env.sh
```

`env.sh` 设置：

- `ZEPHYR_BASE=<workspace>/zephyr`
- `SUNIV_MODULE_DIR=<workspace>/zephyr-suniv`
- `COMPONENTS_MODULE_DIR=<workspace>/zephyr-components`
- `SUNIV_EXAMPLES_DIR=<workspace>/zephyr-suniv-examples`
- `ZEPHYR_EXTRA_MODULES=<workspace>/zephyr-suniv;<workspace>/zephyr-components`
- `PATH` 加入 `<workspace>/.venv/bin`
- 交叉编译工具链

如果默认工具链路径不适用，在 source 之前设置：

```sh
export ZEPHYR_TOOLCHAIN_VARIANT=cross-compile
export CROSS_COMPILE=/path/to/gcc-arm-none-eabi/bin/arm-none-eabi-
source meta/env.sh
```

## 模块

`meta/west.yml` 是唯一的模块清单。通过 `name-allowlist` 过滤 Zephyr 的
manifest：

| 模块 | 用途 |
| --- | --- |
| `picolibc` | 当前所有示例 |
| `littlefs` | LittleFS 示例/配置 |

`picolibc`、`littlefs` 来自过滤后的 Zephyr manifest；`zephyr-components` 是在
`meta/west.yml` 中显式固定版本的 project。
`zephyr-components` 提供 SoC 外部器件的可复用驱动。增加 Zephyr 自带模块时，
把 west project 名追加到 allowlist，然后运行 `west update`。列出所有 project：

```sh
west list -f '{name} {path}'
```

## 构建示例

每个示例使用独立的构建目录。以下命令在工作区根目录执行：

```sh
source meta/env.sh
west build -b mangopi_r3 \
    -d zephyr-suniv-examples/build/spi_nor \
    zephyr-suniv-examples/drivers/spi_nor
```

构建产物在 `zephyr-suniv-examples/build/<sample>/`。

| 示例 | 构建目录（`-d`） | 源路径 |
| --- | --- | --- |
| 驱动：SPI NOR | `zephyr-suniv-examples/build/spi_nor` | `zephyr-suniv-examples/drivers/spi_nor` |
| 驱动：DMA | `zephyr-suniv-examples/build/dma` | `zephyr-suniv-examples/drivers/dma` |
| 驱动：GPIO | `zephyr-suniv-examples/build/gpio` | `zephyr-suniv-examples/drivers/gpio` |
| 驱动：SD/MMC | `zephyr-suniv-examples/build/mmc` | `zephyr-suniv-examples/drivers/mmc` |
| 驱动：counter | `zephyr-suniv-examples/build/counter` | `zephyr-suniv-examples/drivers/counter` |
| 驱动：PWM | `zephyr-suniv-examples/build/evlers-reel-pwm` | `zephyr-suniv-examples/drivers/pwm` |
| 驱动：RGB 显示 | `zephyr-suniv-examples/build/evlers-reel-display` | `zephyr-suniv-examples/drivers/display` |
| 应用：minimal | `zephyr-suniv-examples/build/minimal` | `zephyr-suniv-examples/applications/minimal` |
| 应用：LittleFS | `zephyr-suniv-examples/build/littlefs` | `zephyr-suniv-examples/applications/littlefs` |
| 应用：音频 | `zephyr-suniv-examples/build/evlers-reel-audio` | `zephyr-suniv-examples/applications/audio` |

## 烧录

以下命令在工作区根目录执行。先把板子的 FEL USB 接到主机，`xfel version`
能枚举即可：

```sh
xfel version
```

### RAM 运行

日常开发使用这条路径，只写 DDR，不写 SPI NOR：

```sh
xfel ddr f1c200s
xfel write 0x80000000 zephyr-suniv-examples/build/spi_nor/zephyr/zephyr.bin
xfel exec 0x80000000
```

串口随开发板不同：MangoPi R3 使用 UART1 PA2/PA3，Lichee Nano 使用 UART0
PE0/PE1。接到主机后使用对应串口设备，115200（例如 `/dev/ttyUSB0` 或
`/dev/ttyACM0`）。

### SPI NOR 启动

bootloader 布局：

| 偏移 | 内容 |
| --- | --- |
| `0x000000` | bootloader |
| `0x100000` | 应用镜像或 container |
| `0x900000` | LittleFS storage |

用目标板级 profile（`mangopi_r3`、`lichee_nano` 或 `evlers_reel`）构建
bootloader，把 Zephyr 镜像打包成 container，然后写入两者。板子必须已经在
FEL：

```sh
BOARD=evlers_reel  # 或 mangopi_r3 / lichee_nano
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

`xfel spinor write` 会自动擦除。要从 Zephyr shell 回到 FEL，执行 `fel`；
存在可启动镜像时，`kernel reboot cold` 只是普通重启。

## 测试记录

- 每个示例的测试方法、串口记录和结果：
  `zephyr-suniv-examples/...` 下各示例的 `README.md`；
- 跨示例的 bring-up、MMU/cache、PLL 等记录保存在本仓库之外的工作区；
- 适配状态和驱动支持矩阵：`zephyr-suniv/README.md`。

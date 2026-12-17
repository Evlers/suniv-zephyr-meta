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
│   ├── west.yml               # Zephyr、适配仓库、示例仓库、器件驱动仓库、组件仓库、bootloader 和模块
│   ├── env.sh                 # ZEPHYR_BASE / ZEPHYR_EXTRA_MODULES / ZEPHYR_TOOLCHAIN_VARIANT
│   ├── env.ps1                # Windows PowerShell 环境入口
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
├── zephyr-device-drivers/     # west project：SoC 外部器件驱动
├── zephyr-components/         # west project：库、协议和工具
├── zephyr-suniv-examples/     # west project：示例仓库
└── suniv-bootloader/          # west project：bootloader
```

适配仓库、器件驱动仓库、组件仓库和示例仓库的 README 只描述各自仓库内容。

## 仓库

- 适配仓库：[zephyr-suniv](https://github.com/Evlers/zephyr-suniv)
  - SoC：`soc/allwinner/suniv/`
  - 板级：`boards/allwinner/`
  - 驱动、devicetree binding、ARM9 补丁
- 器件驱动仓库：[zephyr-device-drivers](https://github.com/Evlers/zephyr-device-drivers)
  - SoC 外部器件驱动：面板、触摸、PMIC、音频、传感器
  - devicetree binding 和 vendor prefix
- 组件仓库：[zephyr-components](https://github.com/Evlers/zephyr-components)
  - 可复用非驱动软件组件：库、协议栈和主机侧工具
  - `tools/` 仅为主机侧脚本，不参与固件构建
- 示例仓库：[zephyr-suniv-examples](https://github.com/Evlers/zephyr-suniv-examples)
  - 驱动示例：`drivers/`
  - 应用示例：`applications/`
- Bootloader：[suniv-bootloader](https://github.com/Evlers/suniv-bootloader)
  - 通用 F1C100s/F1C200s bootloader
  - 工作区 profile：[bootloader/README.md](bootloader/README.md)

## 环境搭建

需要 Git、Ninja 和 Arm GNU `arm-none-eabi` 工具链。Python 和 CMake 的最低版本以
[west.yml](west.yml) 固定的 Zephyr 版本为准。Zephyr v4.5.0 要求 Python 3.12 和
CMake 3.28.0 或更新版本。使用 FEL 时还需要 `xfel`。

### 创建并激活虚拟环境

新建工作区时，先创建并进入目录，再创建 `.venv`。已有工作区时直接在根目录创建 `.venv`。
如果当前系统的 `.venv` 已存在，直接激活。

```sh
mkdir suniv-zephyr-workspace
cd suniv-zephyr-workspace
python -m venv .venv
```

如果系统只提供 `python3` 命令，用 `python3 -m venv .venv`。

Linux

```sh
. .venv/bin/activate
```

Windows PowerShell

```powershell
. .\.venv\Scripts\Activate.ps1
```

如果 PowerShell 拦截脚本且本机允许临时调整，可在当前会话执行
`Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` 后重试。

### 初始化和安装依赖

新建工作区时初始化 west 并拉取仓库。仓库已拉取时，直接安装构建依赖。

```sh
pip install west
west init -m https://github.com/Evlers/suniv-zephyr-meta .
west update
```

安装构建依赖：

```sh
pip install -r zephyr/scripts/requirements-base.txt -r suniv-bootloader/tools/kconfig/requirements.txt
```

### 加载工作区环境

搭建完成后，在每个新终端加载对应脚本，设置 Zephyr 路径和交叉编译工具链。
以下命令使用相对路径，请在工作区根目录执行。

Linux

```sh
source meta/env.sh
```

Windows PowerShell

```powershell
& .\meta\env.ps1
```

Windows 从 `PATH` 查找 Arm GCC。需要指定工具链时，加载前在 Linux 执行
`export CROSS_COMPILE=/path/to/bin/arm-none-eabi-`，或在 PowerShell 执行
`$env:CROSS_COMPILE = 'C:/Arm Toolchain/bin/arm-none-eabi-'`。

### 应用补丁

首次构建前应用所有补丁系列：

```sh
python zephyr-suniv/patches/apply.py
```

撤销工作区 `zephyr/` 中的补丁时，显式传入目录和 `revert`：

```sh
python zephyr-suniv/patches/apply.py zephyr revert
```

## 模块

`meta/west.yml` 是唯一的模块清单。通过 `name-allowlist` 过滤 Zephyr 的
manifest：

| 模块 | 用途 |
| --- | --- |
| `picolibc` | 当前所有示例 |
| `littlefs` | LittleFS 示例/配置 |
| `fatfs` | Evlers Reel 综合诊断的 USB 大容量存储 FAT 卷 |
| `nanopb` | esp-hosted 示例的 RPC 序列化 |
| `mbedtls` | Zephyr Wi-Fi 协议栈使用的加密模块 |
| `tf-psa-crypto` | Zephyr Wi-Fi 协议栈使用的 PSA 加密模块 |

`picolibc`、`littlefs`、`fatfs` 来自过滤后的 Zephyr manifest；
`zephyr-device-drivers`、`zephyr-components`、`nanopb`、`mbedtls`、
`tf-psa-crypto` 是在 `meta/west.yml` 中显式固定版本的 project。
`zephyr-device-drivers` 提供 SoC 外部器件的可复用驱动；`zephyr-components`
提供可复用的库、协议栈和主机侧工具。增加 Zephyr
自带模块时，把 west project 名追加到 allowlist，然后运行 `west update`。
列出所有 project：

```sh
west list -f '{name} {path}'
```

## 构建示例

加载工作区环境后，在根目录构建 MangoPi R3 的最小应用：

```sh
west build -b mangopi_r3 -d build/minimal zephyr-suniv-examples/applications/minimal
```

更换示例时，同时替换 `-d` 和源路径。共用源码时，各系统使用各自的构建目录。
每个示例的 README 都给出构建命令和源路径；完整列表见
[zephyr-suniv-examples](https://github.com/Evlers/zephyr-suniv-examples)。

## 烧录

见 [Bootloader 构建、FEL RAM 运行和 SPI NOR 烧录](bootloader/README.zh-CN.md)。

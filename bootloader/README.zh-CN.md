# suniv Bootloader 工作区 Profile

[English](README.md) | 简体中文

通用 [`suniv-bootloader`](https://github.com/Evlers/suniv-bootloader) 的工作区
集成 profile，放在 bootloader 仓库和 Zephyr 适配仓库之外。

## Profile

| Profile | SoC | DRAM | 控制台 | SPI NOR |
| --- | --- | --- | --- | --- |
| [`mangopi_r3`](mangopi_r3/) | F1C200s | 64 MiB | UART1 PA2/PA3 | SPI0 PC0-PC3 |
| [`lichee_nano`](lichee_nano/) | F1C100s | 32 MiB | UART0 PE0/PE1 | SPI0 PC0-PC3 |
| [`evlers_reel`](evlers_reel/) | F1C100s | 32 MiB | UART2 PE7（TX）/ PE8（RX） | SPI0 PC0-PC3 |

每个 profile 目录包含：

- `defconfig`：固定 `0x100000` 应用布局、container 镜像、`0x80000000`
  加载地址；
- `board.json`：时钟、DRAM、控制台和 SPI NOR 引脚配置。

`defconfig` 和 `board.json` 组成一个 profile。defconfig 中的相对路径依次从
profile 目录、命令执行目录、顶层工程目录解析。整个 profile 可以整体移动，
不需要修改文件内容。

三个板型均使用 `CONFIG_BOOT_USING_WATCHDOG=n`。普通示例无需喂狗或确认启动。
若板上的旧 Bootloader 会累计未确认启动次数，请先更新 Bootloader，再安装普通
应用。两份镜像都应使用新的构建目录。

## 构建

先[激活虚拟环境](../README.zh-CN.md#创建并激活虚拟环境)并[加载工作区环境](../README.zh-CN.md#加载工作区环境)，
然后在根目录执行。示例使用 MangoPi R3，换板时请同时更换应用构建目标和 Bootloader profile。

Linux 使用默认的 Unix Makefiles 生成器。

```sh
cmake -S suniv-bootloader -B build/bootloader-mangopi_r3 "-DBOOTLOADER_DEFCONFIG=$PWD/meta/bootloader/mangopi_r3/defconfig"
```

Windows 使用 Ninja。

```powershell
cmake -G Ninja -S suniv-bootloader -B build/bootloader-mangopi_r3 "-DBOOTLOADER_DEFCONFIG=$PWD/meta/bootloader/mangopi_r3/defconfig"
```

配置完成后执行构建。

```sh
cmake --build build/bootloader-mangopi_r3
```

产物为 `build/bootloader-mangopi_r3/bootloader.bin`。

## 连接 FEL

将 `xfel` 加入 `PATH`。Windows 可使用 `suniv-bootloader/tools/sunxi/xfel.exe`，
将其 DLL 保留在同一目录。

首次配置 Windows 时，可以在连接开发板前用 Zadig 安装 FEL 的 WinUSB 驱动。

1. 运行 `suniv-bootloader/tools/sunxi/zadig-2.9.exe`，选择 **Device → Create New Device**。
2. 设备名填 `Allwinner FEL Device`。在 **USB ID** 的第一格填 `1F3A`、第二格填 `EFE8`，第三格留空。
3. 选择 **WinUSB**，点击 **Install Driver**。

让开发板进入 FEL 模式，再通过 USB OTG 口连接电脑。执行以下命令，确认 XFEL 能读到 SoC ID。

```sh
xfel version
```

## RAM 运行

先[构建应用](../README.zh-CN.md#构建示例)。以下命令适用于 MangoPi R3，仅写 DDR。

```sh
xfel ddr
xfel write 0x80000000 build/minimal/zephyr/zephyr.bin
xfel exec 0x80000000
```

## SPI NOR 烧录

确认板子处于 FEL。若正在运行 Zephyr，可在 Shell 中执行 `fel` 返回 FEL。先打包应用，再逐条烧录。
`xfel spinor write` 会自动擦除涉及的区域，前一条失败时先停止。

```sh
python suniv-bootloader/tools/mkcontainer.py --input build/minimal/zephyr/zephyr.bin --output build/minimal/zephyr/zephyr.img --load 0x80000000 --entry 0x80000000
xfel spinor write 0x00000000 build/bootloader-mangopi_r3/bootloader.bin
xfel spinor write 0x00100000 build/minimal/zephyr/zephyr.img
xfel reset
```

| Flash 偏移 | 内容 |
| --- | --- |
| `0x000000` | Bootloader |
| `0x100000` | 应用容器 |
| `0x900000` | LittleFS 存储 |

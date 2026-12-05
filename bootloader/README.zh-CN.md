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

## 构建

在工作区根目录执行：

```sh
BOARD=evlers_reel    # 或 mangopi_r3 / lichee_nano
cmake -S suniv-bootloader -B suniv-bootloader/build-$BOARD \
    -DBOOTLOADER_DEFCONFIG=meta/bootloader/$BOARD/defconfig
cmake --build suniv-bootloader/build-$BOARD -j8
```

产物为 `suniv-bootloader/build-$BOARD/bootloader.bin`。

## 打包和烧录

先构建应用，打包成 container，再写入 bootloader 和 container。板子必须已经在
FEL：

```sh
python3 suniv-bootloader/tools/mkcontainer.py \
    --input  <app>/zephyr/zephyr.bin \
    --output <app>/zephyr/zephyr.img \
    --load 0x80000000 --entry 0x80000000

xfel spinor write 0x00000000 suniv-bootloader/build-$BOARD/bootloader.bin
xfel spinor write 0x00100000 <app>/zephyr/zephyr.img
xfel reset
```

Flash 布局：

| 偏移 | 内容 |
| --- | --- |
| `0x000000` | bootloader |
| `0x100000` | 应用镜像或 container |
| `0x900000` | LittleFS storage |

控制台由 profile 决定：MangoPi R3 使用 UART1 PA2/PA3，Lichee Nano 使用
UART0 PE0/PE1，Evlers Reel 使用 UART2 PE7（TX）/ PE8（RX），均为 115200。
要从 Zephyr shell 回到 FEL，执行 `fel`。

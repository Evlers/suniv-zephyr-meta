# MangoPi R3 Bootloader Profile

[English](README.md) | 简体中文

本目录是通用 [`suniv-bootloader`](https://github.com/Evlers/suniv-bootloader)
在 workspace 集成层的 profile，故意放在 bootloader 仓库和 Zephyr 适配仓库之外：

- `defconfig`：固定 `0x100000` 应用布局、container 镜像、`0x80000000`
  装载地址；
- `board.json`：MangoPi R3 板级配置（UART1 PA2/PA3、SPI0 PC0-PC3）。

`defconfig` 和 `board.json` 组成一个 profile。defconfig 中的相对路径先以本目录
为基准解析，找不到时再回退到命令执行目录，最后回退到顶层工程目录。因此整个
profile 可以整体移动，不需要修改文件内容。

## 构建

从工作区根目录执行：

```sh
cmake -S suniv-bootloader -B suniv-bootloader/build-zephyr \
    -DBOOTLOADER_DEFCONFIG=meta/bootloader/mangopi_r3/defconfig
cmake --build suniv-bootloader/build-zephyr
```

产物是 `suniv-bootloader/build-zephyr/bootloader.bin`。

## 打包和烧录

从工作区根目录执行：

```sh
python3 suniv-bootloader/tools/mkcontainer.py --input <app>/zephyr/zephyr.bin \
    --output <app>/zephyr/zephyr.img --load 0x80000000 --entry 0x80000000

xfel spinor write 0x00000000 suniv-bootloader/build-zephyr/bootloader.bin
xfel spinor write 0x00100000 <app>/zephyr/zephyr.img
```

bootloader 从 `0x00100000` 装载应用；Zephyr 的 storage 从 `0x900000` 开始。

#!/usr/bin/env bash
# Copyright (c) 2026 Evlers
# SPDX-License-Identifier: Apache-2.0
#
# Allwinner suniv Zephyr workspace environment.
#
# T3 layout:
#   <workspace>/meta                    this manifest/tooling repository
#   <workspace>/zephyr                  upstream Zephyr v4.5.0 + ARM9 patches
#   <workspace>/zephyr-suniv            suniv adapter module (SoC + boards)
#   <workspace>/zephyr-device-drivers   reusable external device drivers
#   <workspace>/zephyr-components       reusable libraries, protocols and tools
#   <workspace>/zephyr-suniv-examples   driver and application examples
#   <workspace>/.venv                   Python/west environment
#
# Usage: source meta/env.sh
# A valid pre-set ZEPHYR_BASE selects another checkout; otherwise the sibling
# ../zephyr is used.

_suniv_manifest="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_suniv_workspace="$(cd "$_suniv_manifest/.." && pwd)"

if [ -z "${ZEPHYR_BASE:-}" ] || [ ! -d "$ZEPHYR_BASE" ]; then
	ZEPHYR_BASE="$_suniv_workspace/zephyr"
fi
export ZEPHYR_BASE

export SUNIV_MODULE_DIR="$_suniv_workspace/zephyr-suniv"
export DEVICE_DRIVERS_MODULE_DIR="$_suniv_workspace/zephyr-device-drivers"
export COMPONENTS_MODULE_DIR="$_suniv_workspace/zephyr-components"
export SUNIV_EXAMPLES_DIR="$_suniv_workspace/zephyr-suniv-examples"
export SUNIV_BUILD_DIR="${SUNIV_BUILD_DIR:-$_suniv_workspace/build}"
export ZEPHYR_EXTRA_MODULES="$SUNIV_MODULE_DIR;$DEVICE_DRIVERS_MODULE_DIR;$COMPONENTS_MODULE_DIR"

export ZEPHYR_TOOLCHAIN_VARIANT="${ZEPHYR_TOOLCHAIN_VARIANT:-cross-compile}"
export CROSS_COMPILE="${CROSS_COMPILE:-/usr/local/arm/gcc-arm-none-eabi-10.3-2021.10/bin/arm-none-eabi-}"
export PATH="$_suniv_workspace/.venv/bin:$PATH"

if [ ! -d "$ZEPHYR_BASE" ]; then
	echo "env.sh: ZEPHYR_BASE not found: $ZEPHYR_BASE" >&2
fi
if [ ! -d "$SUNIV_MODULE_DIR" ]; then
	echo "env.sh: suniv adapter module not found: $SUNIV_MODULE_DIR" >&2
fi
if [ ! -d "$DEVICE_DRIVERS_MODULE_DIR" ]; then
	echo "env.sh: device drivers module not found: $DEVICE_DRIVERS_MODULE_DIR" >&2
fi
if [ ! -d "$COMPONENTS_MODULE_DIR" ]; then
	echo "env.sh: components module not found: $COMPONENTS_MODULE_DIR" >&2
fi
if [ ! -x "$_suniv_workspace/.venv/bin/python3" ]; then
	echo "env.sh: venv not found at $_suniv_workspace/.venv" >&2
fi

unset _suniv_manifest _suniv_workspace

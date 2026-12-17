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
# Usage: & .\meta\env.ps1
# A valid pre-set ZEPHYR_BASE selects another checkout; otherwise the sibling
# ../zephyr is used.

& {
    param([string]$manifestDirectory)

    $workspace = Split-Path -Parent $manifestDirectory
    $scripts = Join-Path $workspace '.venv\Scripts'
    $zephyrBase = $env:ZEPHYR_BASE
    if (-not $zephyrBase -or -not (Test-Path -LiteralPath $zephyrBase -PathType Container)) {
        $zephyrBase = Join-Path $workspace 'zephyr'
    }
    $sunivModule = Join-Path $workspace 'zephyr-suniv'
    $deviceDriversModule = Join-Path $workspace 'zephyr-device-drivers'
    $componentsModule = Join-Path $workspace 'zephyr-components'
    $examples = Join-Path $workspace 'zephyr-suniv-examples'

    # Verify the checkouts and virtual environment before exporting settings.
    foreach ($directory in @($zephyrBase, $sunivModule, $deviceDriversModule, $componentsModule, $examples)) {
        if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
            throw "Workspace directory is missing: $directory. Run west update from the workspace root."
        }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $scripts 'python.exe') -PathType Leaf)) {
        throw "Windows virtual environment is missing: $scripts. See meta/README.md."
    }

    # Preserve an explicit CROSS_COMPILE. For cross-compile, look up Arm GCC on PATH.
    $toolchainVariant = $env:ZEPHYR_TOOLCHAIN_VARIANT
    if (-not $toolchainVariant) {
        $toolchainVariant = 'cross-compile'
    }
    if ($toolchainVariant -eq 'cross-compile' -and -not $env:CROSS_COMPILE) {
        $compiler = Get-Command arm-none-eabi-gcc.exe -CommandType Application -ErrorAction SilentlyContinue
        if (-not $compiler) {
            throw 'Add the Arm GNU toolchain bin directory to PATH or set CROSS_COMPILE to its arm-none-eabi- prefix.'
        }
        $env:CROSS_COMPILE = ($compiler.Source -replace 'gcc\.exe$', '').Replace('\', '/')
    }

    # Export the workspace paths used by west and CMake.
    $env:ZEPHYR_BASE = (Resolve-Path -LiteralPath $zephyrBase).Path.Replace('\', '/')
    $env:SUNIV_MODULE_DIR = $sunivModule.Replace('\', '/')
    $env:DEVICE_DRIVERS_MODULE_DIR = $deviceDriversModule.Replace('\', '/')
    $env:COMPONENTS_MODULE_DIR = $componentsModule.Replace('\', '/')
    $env:SUNIV_EXAMPLES_DIR = $examples.Replace('\', '/')
    if (-not $env:SUNIV_BUILD_DIR) {
        $env:SUNIV_BUILD_DIR = (Join-Path $workspace 'build').Replace('\', '/')
    }
    $env:ZEPHYR_EXTRA_MODULES = "$env:SUNIV_MODULE_DIR;$env:DEVICE_DRIVERS_MODULE_DIR;$env:COMPONENTS_MODULE_DIR"
    $env:ZEPHYR_TOOLCHAIN_VARIANT = $toolchainVariant

    # Put the workspace Python and west first on PATH.
    $pathEntries = $env:Path -split ';' | Where-Object { $_ -and $_ -ne $scripts }
    $env:Path = (@($scripts) + @($pathEntries)) -join ';'
} $PSScriptRoot

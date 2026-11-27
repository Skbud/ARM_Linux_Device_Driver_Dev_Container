#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DEPENDENCY_DIR="$WORKSPACE_DIR/dependency"

# defconfig placed in the same directory as this script (override via DEFCONFIG_PATH if needed)
DEFCONFIG_PATH="${DEFCONFIG_PATH:-$SCRIPT_DIR/Custom_defconfig}"

ARCH_NAME="arm"
CROSS_COMPILE_PREFIX="arm-linux-gnueabihf-"

mkdir -p "$DEPENDENCY_DIR"
cd "$DEPENDENCY_DIR"

echo "=================================================="
echo " 2. Linux Kernel Source & Build Pipeline"
echo "=================================================="

if [ ! -d "linux" ]; then
    echo ">>> Cloning Linux Kernel..."
    git clone https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git --depth 1 --branch linux-6.6.y linux
fi

if [ ! -f "$DEFCONFIG_PATH" ]; then
    echo "Error: defconfig not found at '$DEFCONFIG_PATH'" >&2
    exit 1
fi

echo ">>> Applying defconfig from: $DEFCONFIG_PATH"
cd linux
cp "$DEFCONFIG_PATH" .config
make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" olddefconfig

./scripts/config --enable CONFIG_DEBUG_KERNEL --enable CONFIG_DEBUG_INFO
make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" olddefconfig

echo ">>> Building Linux Kernel, zImage, DTB, and modules..."
make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" -j"$(nproc)" zImage dtbs modules

# Copy requested artifacts to dependency dir
cp arch/arm/boot/zImage "$DEPENDENCY_DIR/zImage"
cp arch/arm/boot/dts/nxp/imx/imx6q-sabrelite.dtb "$DEPENDENCY_DIR/imx6q-sabrelite.dtb"
cd ..

echo ">>> Linux Kernel step completed successfully!"
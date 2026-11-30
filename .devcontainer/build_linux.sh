#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DEPENDENCY_DIR="$WORKSPACE_DIR/dependency"

# Optional custom defconfig; if omitted or missing, falls back to vexpress_defconfig
DEFCONFIG_PATH="${DEFCONFIG_PATH:-$SCRIPT_DIR/Custom_defconfig}"
DTB_REL_PATH="arch/arm/boot/dts/arm/vexpress-v2p-ca9.dtb"
DTB_OUT_NAME="vexpress-v2p-ca9.dtb"

ARCH_NAME="arm"
CROSS_COMPILE_PREFIX="arm-linux-gnueabihf-"

mkdir -p "$DEPENDENCY_DIR"
cd "$DEPENDENCY_DIR"

echo "=================================================="
echo " 2. Linux Kernel Source & Build Pipeline (vexpress-a9)"
echo "=================================================="

if [ ! -d "linux" ]; then
    echo ">>> Cloning Linux Kernel..."
    git clone https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git --depth 1 --branch linux-6.6.y linux
fi

cd linux
make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" mrproper

if [ -f "$DEFCONFIG_PATH" ]; then
    echo ">>> Applying custom defconfig from: $DEFCONFIG_PATH"
    cp "$DEFCONFIG_PATH" .config
    make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" olddefconfig
else
    echo ">>> Custom defconfig not found at '$DEFCONFIG_PATH'; using vexpress_defconfig..."
    make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" vexpress_defconfig
fi

# Ensure initramfs and devtmpfs are available for rootfs.cpio.gz + /init
./scripts/config \
    --enable CONFIG_BLK_DEV_INITRD \
    --enable CONFIG_DEVTMPFS \
    --enable CONFIG_DEVTMPFS_MOUNT \
    --enable CONFIG_DEBUG_KERNEL \
    --enable CONFIG_DEBUG_INFO

make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" olddefconfig

echo ">>> Building Linux Kernel, zImage, DTB, and modules..."
make ARCH="$ARCH_NAME" CROSS_COMPILE="$CROSS_COMPILE_PREFIX" -j"$(nproc)" zImage dtbs modules

# Copy artifacts to dependency dir
cp arch/arm/boot/zImage "$DEPENDENCY_DIR/zImage"
cp "$DTB_REL_PATH" "$DEPENDENCY_DIR/$DTB_OUT_NAME"
cd ..

echo ">>> Linux Kernel step completed successfully!"
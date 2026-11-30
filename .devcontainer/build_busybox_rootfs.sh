#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DEPENDENCY_DIR="$WORKSPACE_DIR/dependency"

mkdir -p "$DEPENDENCY_DIR"
cd "$DEPENDENCY_DIR"

echo "=================================================="
echo " 3. BusyBox, RootFS & CPIO (vexpress-a9)"
echo "=================================================="

# 1. BusyBox Source & Compilation
if [ ! -d "busybox" ]; then
    echo ">>> Cloning BusyBox..."
    git clone https://git.busybox.net/busybox --depth 1 --branch 1_36_1 busybox
fi

echo ">>> Configuring BusyBox (static build)..."
cd busybox
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- mrproper
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- defconfig
sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config

echo ">>> Compiling BusyBox..."
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- -j"$(nproc)"
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- CONFIG_PREFIX="$DEPENDENCY_DIR/rootfs" install
cd "$DEPENDENCY_DIR"

# 2. RootFS Base Directories & Standard Kernel Modules
echo ">>> Setting up RootFS base directories..."
rm -rf "$DEPENDENCY_DIR/rootfs"
mkdir -p "$DEPENDENCY_DIR/rootfs"
cd busybox
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- CONFIG_PREFIX="$DEPENDENCY_DIR/rootfs" install
cd "$DEPENDENCY_DIR/rootfs"
mkdir -p proc sys dev root etc usr/bin usr/sbin usr/local/bin lib/modules

cd "$DEPENDENCY_DIR/linux"
KERNEL_VERSION=$(cat include/config/kernel.release)
echo ">>> Detected Kernel Version: $KERNEL_VERSION"

echo ">>> Installing standard kernel modules..."
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- INSTALL_MOD_PATH="$DEPENDENCY_DIR/rootfs" modules_install

# 3. Create /init Script (no custom .ko preloading; sets up mounts and eth0)
echo ">>> Creating /init script..."
cat << 'EOF' > "$DEPENDENCY_DIR/rootfs/init"
#!/bin/sh
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev || mdev -s

# Bring up eth0 for QEMU user networking / TFTP (host = 10.0.2.2)
if [ -d /sys/class/net/eth0 ]; then
    ip link set eth0 up
    if command -v udhcpc >/dev/null 2>&1; then
        udhcpc -i eth0 -n -q -t 2 >/dev/null 2>&1 || ip addr add 10.0.2.15/24 dev eth0
    else
        ip addr add 10.0.2.15/24 dev eth0
    fi
fi

cd /root
echo "=== ARM Linux (vexpress-a9) Booted Successfully ==="
exec setsid cttyhack /bin/sh
EOF
chmod +x "$DEPENDENCY_DIR/rootfs/init"

# 4. Create Guest Helper Scripts for TFTP Fetch & Live Module Reload
echo ">>> Creating guest helper scripts (mod-fetch, mod-reload)..."
cat << 'EOF' > "$DEPENDENCY_DIR/rootfs/usr/local/bin/mod-fetch"
#!/bin/sh
set -e
MOD_NAME="${1:-my_module}"
TFTP_HOST="${2:-10.0.2.2}"
KO_FILE="${MOD_NAME}.ko"

cd /root
ip link set eth0 up 2>/dev/null || true
ip addr show dev eth0 | grep -q "inet " || ip addr add 10.0.2.15/24 dev eth0

rm -f "/root/$KO_FILE"
tftp -g -r "$KO_FILE" "$TFTP_HOST"
ls -lh "/root/$KO_FILE"
EOF
chmod +x "$DEPENDENCY_DIR/rootfs/usr/local/bin/mod-fetch"

cat << 'EOF' > "$DEPENDENCY_DIR/rootfs/usr/local/bin/mod-reload"
#!/bin/sh
set -e
MOD_NAME="${1:-my_module}"
TFTP_HOST="${2:-10.0.2.2}"
KO_FILE="${MOD_NAME}.ko"

cd /root
if lsmod | awk '{print $1}' | grep -qx "$MOD_NAME"; then
    rmmod "$MOD_NAME"
fi

rm -f "/root/$KO_FILE"
tftp -g -r "$KO_FILE" "$TFTP_HOST"
insmod "/root/$KO_FILE"
lsmod | grep -E "^(Module|$MOD_NAME)\b" || true
dmesg | tail -n 15
EOF
chmod +x "$DEPENDENCY_DIR/rootfs/usr/local/bin/mod-reload"

# 5. Generate Final CPIO Archive
echo ">>> Generating rootfs.cpio.gz archive..."
cd "$DEPENDENCY_DIR/rootfs"
find . -print0 | cpio --null -ov --format=newc | gzip -9 > "$DEPENDENCY_DIR/rootfs.cpio.gz"
cd "$DEPENDENCY_DIR"

echo "=================================================="
echo " BusyBox & RootFS build complete (no preloaded LKM)!"
echo "=================================================="
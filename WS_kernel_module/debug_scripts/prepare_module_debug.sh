#!/usr/bin/env bash
set -euo pipefail

MOD_DIR="/workspaces/ARM_Linux_Device_Driver_Dev_Container/WS_kernel_module"
KDIR="/workspaces/ARM_Linux_Device_Driver_Dev_Container/dependency/linux"
KO_PATH="${MOD_DIR}/my_module.ko"
RELOC_KO="/tmp/my_module_reloc.ko"
LD_BIN="${CROSS_COMPILE:-arm-linux-gnueabihf-}ld"

export PWD="${MOD_DIR}"
cd "${MOD_DIR}"
make -C "${KDIR}" M="${MOD_DIR}" -j"$(nproc)" modules
"${LD_BIN}" -r "${KO_PATH}" -o "${RELOC_KO}"
echo "Built ${KO_PATH} and generated ${RELOC_KO}"
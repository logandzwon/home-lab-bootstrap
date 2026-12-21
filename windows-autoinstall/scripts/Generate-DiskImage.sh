#!/usr/bin/env bash

set -euo pipefail
umask 077

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

BUILD_DIR="${PROJECT_DIR}/build"
OUTPUT_DIR="${PROJECT_DIR}/output"
IMAGE="${OUTPUT_DIR}/windows-autoinstall.img"

IMAGE_SIZE="16g"
VOLUME_NAME="WININSTALL"

DEVICE=""
MOUNT_DIR=""

cleanup() {
    if [[ -n "${DEVICE}" ]]; then
        hdiutil detach "${DEVICE}" || true
    fi

    if [[ -n "${MOUNT_DIR}" ]]; then
        rmdir "${MOUNT_DIR}" 2>/dev/null || true
    fi
}

trap cleanup EXIT

mkdir -p "${OUTPUT_DIR}"

if [[ -e "${IMAGE}" ]]; then
    echo "ERROR: Output image already exists: ${IMAGE}"
    exit 1
fi

if [[ ! -f "${BUILD_DIR}/efi/boot/bootx64.efi" ]]; then
    echo "ERROR: UEFI bootloader not found."
    exit 1
fi

if [[ -n "$(find "${BUILD_DIR}" -type f -size +4294967295c -print)" ]]; then
    echo "ERROR: Files exceeding FAT32 size limit found."
    exit 1
fi

echo "=== CREATE RAW DISK IMAGE ==="

mkfile -n "${IMAGE_SIZE}" "${IMAGE}"
chmod 600 "${IMAGE}"

echo "=== ATTACH DISK IMAGE ==="

DEVICE="$(
    hdiutil attach \
        -imagekey diskimage-class=CRawDiskImage \
        -nomount \
        "${IMAGE}" |
    awk '/^\/dev\/disk[0-9]+[[:space:]]/ {print $1; exit}'
)"

if [[ ! "${DEVICE}" =~ ^/dev/disk[0-9]+$ ]]; then
    echo "ERROR: Unable to identify attached disk image."
    exit 1
fi

echo "Attached image: ${DEVICE}"

echo "=== CREATE GPT AND FAT32 EFI PARTITION ==="

diskutil partitionDisk "${DEVICE}" \
    GPT \
    FAT32 "${VOLUME_NAME}" R

echo "=== MOUNT INSTALLATION FILESYSTEM ==="

MOUNT_DIR="$(mktemp -d)"

sudo mount_msdos \
    -o noowners \
    "${DEVICE}s1" \
    "${MOUNT_DIR}"

echo "=== COPY INSTALLATION FILES ==="

sudo rsync -rth --progress \
    "${BUILD_DIR}/" \
    "${MOUNT_DIR}/"

echo "=== VERIFY UEFI BOOTLOADER ==="

test -f "${MOUNT_DIR}/efi/boot/bootx64.efi"

sync

echo "=== DETACH DISK IMAGE ==="

sudo umount "${MOUNT_DIR}"

hdiutil detach "${DEVICE}"
DEVICE=""

rmdir "${MOUNT_DIR}"
MOUNT_DIR=""

echo "=== IMAGE COMPLETE ==="

ls -lh "${IMAGE}"
du -h "${IMAGE}"

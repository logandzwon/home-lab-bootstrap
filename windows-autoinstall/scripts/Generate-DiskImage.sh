#!/usr/bin/env bash

set -euo pipefail
umask 077

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

BUILD_DIR="${PROJECT_DIR}/build"
OUTPUT_DIR="${PROJECT_DIR}/output"
IMAGE="${OUTPUT_DIR}/${1:-windows-autoinstall-v3.img}"

IMAGE_SIZE="9g"
VOLUME_NAME="WININSTALL"

DEVICE=""
MOUNT_DIR=""

cleanup() {
    if [[ -n "${DEVICE}" ]]; then
        diskutil eject "${DEVICE}" || true
    fi
}

trap cleanup EXIT

mkdir -p "${OUTPUT_DIR}"

command -v sgdisk >/dev/null

if [[ -e "${IMAGE}" ]]; then
    echo "ERROR: Output image already exists: ${IMAGE}"
    exit 1
fi

for FILE in \
    efi/boot/bootx64.efi \
    efi/microsoft/boot/bcd \
    boot/boot.sdi \
    sources/boot.wim \
    sources/install.swm \
    .autoinstall-media
do
    if [[ ! -f "${BUILD_DIR}/${FILE}" ]]; then
        echo "ERROR: Missing ${FILE}"
        exit 1
    fi
done

if [[ -n "$(find "${BUILD_DIR}" \
    \( -path "${BUILD_DIR}/winpe-servicing" -o -path "${BUILD_DIR}/wim-servicing" \) -prune -o \
    -type f -size +4294967295c -print)" ]]; then
    echo "ERROR: Files exceeding FAT32 size limit found."
    exit 1
fi

echo "=== CREATE RAW DISK IMAGE ==="

mkfile -n "${IMAGE_SIZE}" "${IMAGE}"
chmod 600 "${IMAGE}"

echo "=== CREATE GPT EFI PARTITION ==="

sgdisk \
    --clear \
    --new=1:2048:0 \
    --typecode=1:ef00 \
    --change-name=1:"${VOLUME_NAME}" \
    "${IMAGE}"

sgdisk --verify "${IMAGE}"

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

echo "=== FORMAT FAT32 ==="

sudo newfs_msdos \
    -F 32 \
    -v "${VOLUME_NAME}" \
    "${DEVICE}s1"

echo "=== MOUNT INSTALLATION FILESYSTEM ==="

diskutil mount "${DEVICE}s1"

MOUNT_DIR="$(
    diskutil info -plist "${DEVICE}s1" |
    plutil -extract MountPoint raw -o - -
)"

if [[ -z "${MOUNT_DIR}" || ! -d "${MOUNT_DIR}" ]]; then
    echo "ERROR: Unable to locate mounted filesystem."
    exit 1
fi

echo "Mounted at: ${MOUNT_DIR}"

echo "=== COPY INSTALLATION FILES ==="

rsync -rth --progress \
    --exclude='/winpe-servicing/' --exclude='/wim-servicing/' \
    "${BUILD_DIR}/" \
    "${MOUNT_DIR}/"

echo "=== VERIFY INSTALLATION MEDIA ==="

test -f "${MOUNT_DIR}/efi/boot/bootx64.efi"
test -f "${MOUNT_DIR}/sources/boot.wim"
test -f "${MOUNT_DIR}/sources/install.swm"
test -f "${MOUNT_DIR}/.autoinstall-media"

df -h "${MOUNT_DIR}"

sync

echo "=== DETACH DISK IMAGE ==="

diskutil eject "${DEVICE}"
DEVICE=""

echo "=== IMAGE COMPLETE ==="

ls -lh "${IMAGE}"
du -h "${IMAGE}"

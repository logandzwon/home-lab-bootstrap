#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

ISO='./ubuntu-26.04.1-live-server-amd64.iso'
TYPE='autoinstall'
OUTPUT="ubuntu-$TYPE.iso"
TEMP="ubuntu-$TYPE.new.iso"

# Required input files
for file in \
    "$ISO" \
    "$TYPE.yaml" \
    grub.cfg \
    rescue/user-data \
    rescue/meta-data
do
    test -f "$file"
done

# Extract original checksums
rm -f md5sum.txt

xorriso -osirrox on \
    -indev "$ISO" \
    -extract /md5sum.txt md5sum.txt

chmod u+w md5sum.txt

# Remove outdated checksums
sed -i '' \
    -e '/  \.\/boot\/grub\/grub.cfg$/d' \
    -e '/  \.\/$TYPE.yaml$/d' \
    -e '/  \.\/autousb\/$TYPE.yaml$/d' \
    -e '/  \.\/rescue\/user-data$/d' \
    -e '/  \.\/rescue\/meta-data$/d' \
    md5sum.txt

# Generate updated checksums
printf '%s  ./boot/grub/grub.cfg\n' \
    "$(md5 -q grub.cfg)" >> md5sum.txt

printf '%s  ./autousb/autoinstall.yaml\n' \
    "$(md5 -q "$TYPE.yaml")" >> md5sum.txt

printf '%s  ./rescue/user-data\n' \
    "$(md5 -q rescue/user-data)" >> md5sum.txt

printf '%s  ./rescue/meta-data\n' \
    "$(md5 -q rescue/meta-data)" >> md5sum.txt

chmod a-w md5sum.txt

# Build new ISO without deleting the working image
rm -f "$TEMP"

xorriso \
    -indev "$ISO" \
    -outdev "$TEMP" \
    -map "$TYPE.yaml" /autousb/autoinstall.yaml \
    -map rescue/user-data /rescue/user-data \
    -map rescue/meta-data /rescue/meta-data \
    -map grub.cfg /boot/grub/grub.cfg \
    -map md5sum.txt /md5sum.txt \
    -chown_r 0 /autousb -- \
    -chgrp_r 0 /autousb -- \
    -chmod 0755 /autousb -- \
    -chmod 0644 /autousb/autoinstall.yaml -- \
    -boot_image any replay

# Replace the previous ISO only after a successful build
mv -f "$TEMP" "$OUTPUT"

echo
echo "=== BUILD COMPLETE ==="
ls -lh "$OUTPUT"

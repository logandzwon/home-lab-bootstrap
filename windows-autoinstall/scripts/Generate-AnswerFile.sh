#!/usr/bin/env bash

set -euo pipefail
umask 077

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

PASSWORD_FILE="${HOME}/Documents/Lab/secrets/windows-autoinstall/ladmin.password"
TEMPLATE="${PROJECT_DIR}/templates/Autounattend.xml"
OUTPUT="${PROJECT_DIR}/build/scripts/Autounattend.template.xml"

python3 - "${PASSWORD_FILE}" "${TEMPLATE}" "${OUTPUT}" <<'PYTHON'
import sys
from pathlib import Path
from xml.sax.saxutils import escape

password = Path(sys.argv[1]).read_text().rstrip("\r\n")
template = Path(sys.argv[2]).read_text()
output = Path(sys.argv[3])

if not password:
    raise SystemExit("Administrator password is empty.")

for placeholder in ("__LADMIN_PASSWORD__", "__TARGET_DISK__", "__MEDIA_ROOT__"):
    if template.count(placeholder) != 1:
        raise SystemExit(f"Invalid placeholder: {placeholder}")

output.write_text(
    template.replace("__LADMIN_PASSWORD__", escape(password)),
    encoding="utf-8"
)

output.chmod(0o600)
PYTHON

xmllint --noout "${OUTPUT}"

echo "Answer file generated successfully."

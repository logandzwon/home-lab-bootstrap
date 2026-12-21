

#Check all nodes:
#ansible-playbook site.yml --tags firmware -e check_firmware=true

#Update one node:
#ansible-playbook site.yml --tags firmware --limit casablanca -e allow_firmware_upgrade=true



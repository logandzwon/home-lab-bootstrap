#!/bin/bash
# Set Ansible environment variables


export PYTHONWARNINGS='ignore:DSA is deprecated'


export CF_ACME_TOKEN="$(
    python3 -c 'import json,base64,sys; print(base64.b64decode(json.load(sys.stdin)["data"]["api-token"]).decode())' \
    < ~/Documents/Lab/secrets/cert-manager/cloudflare-api-token.json
)"
#read -rs 'CF_ACME_TOKEN?Cloudflare ACME token: '
echo
export CF_ACME_TOKEN


export CF_DNS_TOKEN="$(
    python3 -c 'import json,base64,sys; print(base64.b64decode(json.load(sys.stdin)["data"]["api-token"]).decode())' \
    < ~/Documents/Lab/secrets/external-dns/cloudflare-api-token.json
)"

#read -rs 'CF_DNS_TOKEN?Cloudflare ExternalDNS token: '
echo
export CF_DNS_TOKEN



export UNIFI_API_KEY="$(
    python3 -c 'import json,base64,sys; print(base64.b64decode(json.load(sys.stdin)["data"]["UNIFI_API_KEY"]).decode())' \
    < ~/Documents/Lab/secrets/external-dns/unifi-dns-secret.json
)"
#read -rs 'UNIFI_API_KEY?UniFi API key: '
echo
export UNIFI_API_KEY


source ./infrastructure/.venv/bin/activate

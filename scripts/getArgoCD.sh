#!/bin/bash
# Get creds

echo "URL:      https://argocd.k8s.rachelleela.com"
echo "Username: admin"
echo "Password:" $(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -D ; echo)

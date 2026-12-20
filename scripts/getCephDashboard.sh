#!/bin/bash
# Get creds

echo "URL:      https://ceph.k8s.rachelleela.com"
echo "Username: admin"
echo "Password:" $(kubectl -n rook-ceph get secret rook-ceph-dashboard-password -o jsonpath='{.data.password}' | base64 -d; echo)

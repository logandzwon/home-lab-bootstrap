#!/bin/bash
#

echo "URL:      grafana.k8s.rachelleela.com"
echo "Username:" $(kubectl -n monitoring get secret lab-grafana -o jsonpath='{.data.admin-user}' | base64 -d; echo)
echo "Password:" $(kubectl -n monitoring get secret lab-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo)

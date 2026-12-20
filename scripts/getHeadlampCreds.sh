#!/bin/bash
# get

echo "URL:   https://headlamp.k8s.rachelleela.com"

#Headlamp uses a Kubernetes bearer token rather than a username and password.

#Find the available service accounts:
#kubectl -n headlamp get serviceaccounts

#If our administrative service account is named headlamp-admin, generate a token with:
#kubectl -n headlamp create token headlamp-admin --duration=24h

echo "Token:" $(kubectl -n headlamp create token headlamp-admin --duration=6h)

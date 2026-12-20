# Kubernetes Bare-Metal Platform

This is the root folder for the bare metal k8s build system.


The following folders and files are not included for security or size.

|-ubuntu-autoinstall ( ubuntu-26.04.1-live-server-amd64.iso ubuntu-autoinstall.iso ) ubuntu ISO and custom build ISO
|
|-infrastructure   https://github.com/logandzwon/home-lab-infrastructure   Ansilbe configuration
|
|-workloads        https://github.com/logandzwon/home-lab-worklaods        Argo CD configuration
|
|-secrets
  |
  |-argocd ( github-deploy-key   github-deploy-key.pub ) this are keys for Argo CD
  |
  |-external-dns ( cloudflare-api-token.json   unifi-dns-secret.json ) API keys
  |
  |-luks-recovery ( *-luks-recovery.key ) LUKS recovery keys



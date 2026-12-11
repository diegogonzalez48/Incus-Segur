#!/usr/bin/env bash
# Lab 2 · pc01 i atacant: eines de prova (curl, netcat i Nmap). Només contra aquest laboratori.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
falten=()
for eina in curl nc nmap; do command -v "$eina" > /dev/null || falten+=("$eina"); done
if [ ${#falten[@]} -gt 0 ]; then
  apt-get update -q
  apt-get -y -q install curl netcat-openbsd nmap
fi
echo "Eines a punt: $(command -v curl nc nmap | tr '\n' ' ')"

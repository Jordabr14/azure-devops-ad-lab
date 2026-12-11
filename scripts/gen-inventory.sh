#!/usr/bin/env bash
# Genera ansible/inventory.ini con las IPs publicas de las VMs web (terraform output)
cd "$(dirname "$0")/../terraform" || exit 1
IPS=$(terraform output -json web_public_ips | python3 -c "import sys,json; print(' '.join(json.load(sys.stdin)))")
{
  echo "[web]"
  i=1
  for ip in $IPS; do
    echo "lab-web-$i ansible_host=$ip"
    i=$((i+1))
  done
} > ../ansible/inventory.ini
cat ../ansible/inventory.ini

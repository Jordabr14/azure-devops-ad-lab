#!/usr/bin/env bash
# Prueba LDAP contra el AD. Ejecutar dentro de web-1: bash test-ldap.sh [usuario]
command -v ldapwhoami >/dev/null || sudo apt-get install -y ldap-utils
AD_IP="${AD_IP:-10.0.2.10}"
LDAP_USER="${1:-ana}"

echo "1) Puerto 389 de $AD_IP"
timeout 3 bash -c "</dev/tcp/$AD_IP/389" && echo "   ABIERTO" || { echo "   BLOQUEADO"; exit 1; }

echo "2) Login de $LDAP_USER"
ldapwhoami -x -H "ldap://$AD_IP" -D "$LDAP_USER@lab.internal" -W

echo "3) Usuarios de LabUsers"
ldapsearch -x -H "ldap://$AD_IP" -D "$LDAP_USER@lab.internal" -W \
  -b "OU=LabUsers,DC=lab,DC=internal" "(objectClass=user)" sAMAccountName | grep sAMAccountName

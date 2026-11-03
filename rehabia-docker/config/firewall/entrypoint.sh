#!/bin/sh
set -e
echo "[FW-BIO-01] Instalando nftables e iproute2..."
apk add --no-cache nftables iproute2 iptables >/dev/null 2>&1

echo "[FW-BIO-01] Aplicando matriz de reglas Inter-VLAN (Política Default Deny)..."
nft -f /etc/nftables.conf

echo "[FW-BIO-01] Reglas cargadas correctamente. Firewall activo."
nft list ruleset
tail -f /dev/null

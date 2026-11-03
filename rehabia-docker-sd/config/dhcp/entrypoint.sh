#!/bin/sh
set -e
echo "[SRV-DC01-DHCP] Instalando ISC DHCP Server..."
apk add --no-cache dhcp >/dev/null 2>&1
mkdir -p /var/lib/dhcp
touch /var/lib/dhcp/dhcpd.leases

echo "[SRV-DC01-DHCP] Validando sintaxis de /etc/dhcp/dhcpd.conf..."
dhcpd -t -cf /etc/dhcp/dhcpd.conf

echo "[SRV-DC01-DHCP] Iniciando demonio DHCP en primer plano..."
exec dhcpd -4 -f -d --no-pid -cf /etc/dhcp/dhcpd.conf

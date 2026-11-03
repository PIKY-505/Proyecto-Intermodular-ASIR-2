#!/bin/bash
# ==============================================================================
# PROYECTO CLÍNICA REHABIA - CONSULTORA NEUTRON
# Script de Aprovisionamiento y Configuración del Host (Raspberry Pi OS / Debian ARM64)
# ==============================================================================
set -e

CYAN='\033[0;36m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}============================================================================${NC}"
echo -e "${CYAN}  CONFIGURACIÓN DEL SISTEMA HOST - CLÍNICA REHABIA                          ${NC}"
echo -e "${CYAN}  Sistema Objetivo: Raspberry Pi OS Lite (64-bit Debian ARM64)              ${NC}"
echo -e "${CYAN}============================================================================${NC}"

# 1. Comprobación de privilegios de administración
if [ "$(id -u)" -ne 0 ]; then
    echo -e "${RED}[ERROR] Este script debe ejecutarse con privilegios de root o vía 'sudo'.${NC}"
    exit 1
fi

CURRENT_USER="${SUDO_USER:-$USER}"

# 2. Configuración persistente del Kernel y Parámetros de Red
echo -e "${GREEN}[1/6] Configurando reenvío de paquetes y parámetros de red del kernel...${NC}"
cat << 'EOF' > /etc/sysctl.d/99-rehabia.conf
net.ipv4.ip_forward = 1
net.ipv4.conf.all.forwarding = 1
net.ipv6.conf.all.forwarding = 1
net.ipv4.conf.all.rp_filter = 0
net.ipv4.conf.default.rp_filter = 0
net.bridge.bridge-nf-call-iptables = 0
net.bridge.bridge-nf-call-ip6tables = 0
net.bridge.bridge-nf-call-arptables = 0
EOF

sysctl --system >/dev/null 2>&1 || sysctl -p /etc/sysctl.d/99-rehabia.conf >/dev/null 2>&1

# Carga de módulos de red para iptables y WireGuard
modprobe iptable_nat 2>/dev/null || true
modprobe ip_tables 2>/dev/null || true
modprobe wireguard 2>/dev/null || true

cat << 'EOF' > /etc/modules-load.d/rehabia.conf
iptable_nat
ip_tables
wireguard
EOF

# 3. Instalación de paquetes y utilidades esenciales
echo -e "${GREEN}[2/6] Actualizando repositorios e instalando utilidades de red y sistema...${NC}"
apt-get update -qq
apt-get install -y --no-install-recommends \
    curl \
    ca-certificates \
    gnupg \
    wireguard-tools \
    dnsutils \
    iproute2 \
    net-tools \
    iptables \
    jq \
    htop \
    tree

# 4. Instalación de Docker Engine y Docker Compose
echo -e "${GREEN}[3/6] Verificando e instalando Docker Engine oficial para ARM64...${NC}"
if ! command -v docker &> /dev/null; then
    echo "[+] Instalando Docker Engine mediante el instalador oficial..."
    curl -fsSL https://get.docker.com | sh
else
    echo "[+] Docker Engine ya se encuentra instalado."
fi

# Iniciar y habilitar servicio Docker
systemctl enable --now docker

# Agregar el usuario no root al grupo docker
if [ -n "$CURRENT_USER" ] && id "$CURRENT_USER" &>/dev/null; then
    usermod -aG docker "$CURRENT_USER"
    echo "[+] Usuario '$CURRENT_USER' incorporado al grupo 'docker'."
fi

# 5. Configuración de permisos del proyecto
echo -e "${GREEN}[4/6] Estableciendo permisos de ejecución en scripts de infraestructura...${NC}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
chmod -R a+rX "$PROJECT_DIR/config" "$PROJECT_DIR/scripts"
chmod +x "$PROJECT_DIR/deploy_rehabia.sh" \
         "$PROJECT_DIR/config/firewall/entrypoint.sh" \
         "$PROJECT_DIR/config/dhcp/entrypoint.sh" \
         "$PROJECT_DIR/config/samba/entrypoint.sh" \
         "$PROJECT_DIR/config/backup/entrypoint.sh" \
         "$PROJECT_DIR/config/backup/backup_321.sh" \
         "$PROJECT_DIR/config/backup/restore_drill.sh" \
         "$PROJECT_DIR/scripts/run_pruebas_tribunal.sh"

# 6. Creación y activación del Servicio Systemd para autoarranque
echo -e "${GREEN}[5/6] Registrando servicio systemd para arranque automático (rehabia-stack)...${NC}"
cat << EOF > /etc/systemd/system/rehabia-stack.service
[Unit]
Description=Infraestructura Dockerizada Clínica Rehabia
After=docker.service network-online.target
Wants=docker.service network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=$PROJECT_DIR
ExecStart=$PROJECT_DIR/deploy_rehabia.sh
ExecStop=/usr/bin/docker compose down
TimeoutStartSec=300

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable rehabia-stack.service

echo -e "${GREEN}[6/6] Configuración del host completada con éxito.${NC}"
echo -e "${CYAN}============================================================================${NC}"
echo -e "${CYAN}  El sistema está listo para arrancar la infraestructura:                   ${NC}"
echo -e "${CYAN}  Ejecuta: './deploy_rehabia.sh' o 'systemctl start rehabia-stack'          ${NC}"
echo -e "${CYAN}============================================================================${NC}"

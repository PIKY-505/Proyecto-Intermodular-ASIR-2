#!/bin/bash
set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

ENV_FILE="$SCRIPT_DIR/.env"

if [ ! -r "$ENV_FILE" ]; then
    echo "[ERROR] No existe o no se puede leer $ENV_FILE"
    exit 1
fi

compose() {
    docker compose --env-file "$ENV_FILE" "$@"
}

echo "============================================================================"
echo "  DESPLIEGUE AUTOMATIZADO INFRAESTRUCTURA CLÍNICA REHABIA (RASPBERRY PI)   "
echo "  Consultora: NeuTroN | Arquitectura: ARM64 / x86_64 Docker Compose        "
echo "============================================================================"

# 1. Comprobar e instalar Docker y Docker Compose si no existen en la Raspberry Pi
if ! command -v docker &> /dev/null; then
    echo "[+] Docker no detectado. Instalando Docker Engine oficial..."
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker "$USER"
fi

# 2. Validar configuración de Docker Compose y variables obligatorias
echo "[+] Validando configuración de Docker Compose y variables obligatorias..."
compose config --quiet

# 3. Habilitar reenvío de paquetes IPv4 y módulos de red en el host
echo "[+] Habilitando net.ipv4.ip_forward=1 y módulos iptables/wireguard..."
if [ "$(id -u)" -eq 0 ]; then
    sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
    sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
    sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true
    sysctl -w net.bridge.bridge-nf-call-arptables=0 >/dev/null 2>&1 || true
    modprobe iptable_nat 2>/dev/null || true
    modprobe ip_tables 2>/dev/null || true
    modprobe wireguard 2>/dev/null || true
elif sudo -n true 2>/dev/null; then
    sudo -n sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
    sudo -n sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
    sudo -n sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true
    sudo -n sysctl -w net.bridge.bridge-nf-call-arptables=0 >/dev/null 2>&1 || true
    sudo -n modprobe iptable_nat 2>/dev/null || true
    sudo -n modprobe ip_tables 2>/dev/null || true
    sudo -n modprobe wireguard 2>/dev/null || true
fi

# 4. Asegurar permisos de ejecución en todos los entrypoints y compatibilidad SELinux
echo "[+] Configurando permisos y contexto SELinux en ficheros de configuración..."
chmod -R a+rX config/ scripts/
chmod +x config/firewall/entrypoint.sh \
         config/dhcp/entrypoint.sh \
         config/samba/entrypoint.sh \
         config/backup/entrypoint.sh \
         config/backup/backup_321.sh \
         config/backup/restore_drill.sh \
         scripts/run_pruebas_tribunal.sh

if command -v chcon &>/dev/null; then
    chcon -R -t container_file_t config/ 2>/dev/null || true
fi

# 5. Levantar todos los contenedores de la arquitectura (compilando imágenes locales)
echo "[+] Levantando infraestructura de red, servidores CPD y nodos de prueba..."
compose up -d --build

echo "[+] Esperando 15 segundos a que inicialicen PostgreSQL, OpenLDAP y Samba..."
sleep 15

# 6. Inicializar clientes corporativos WireGuard si el panel está vacío
echo "[+] Comprobando clientes corporativos en concentrador WireGuard..."
WG_COOKIE=$(mktemp)
curl -s -c "$WG_COOKIE" -X POST http://localhost:51821/api/session -H "Content-Type: application/json" -d '{"password":"Rehabia_VPN_2026!"}' >/dev/null 2>&1 || true
CLIENTS_COUNT=$(curl -s -b "$WG_COOKIE" http://localhost:51821/api/wireguard/client 2>/dev/null | grep -o '"id"' | wc -l || echo 0)
if [ "$CLIENTS_COUNT" -eq 0 ]; then
    echo "[+] Creando perfiles VPN para Dirección, Fisioterapia, Administración y Soporte..."
    curl -s -b "$WG_COOKIE" -X POST http://localhost:51821/api/wireguard/client -H "Content-Type: application/json" -d '{"name":"Direccion-LMartin"}' >/dev/null 2>&1 || true
    curl -s -b "$WG_COOKIE" -X POST http://localhost:51821/api/wireguard/client -H "Content-Type: application/json" -d '{"name":"Fisioterapia-AGarcia"}' >/dev/null 2>&1 || true
    curl -s -b "$WG_COOKIE" -X POST http://localhost:51821/api/wireguard/client -H "Content-Type: application/json" -d '{"name":"Administracion-JOrtiz"}' >/dev/null 2>&1 || true
    curl -s -b "$WG_COOKIE" -X POST http://localhost:51821/api/wireguard/client -H "Content-Type: application/json" -d '{"name":"Soporte-IT-NeuTroN"}' >/dev/null 2>&1 || true
fi
rm -f "$WG_COOKIE"

compose ps
echo ""
echo "============================================================================"
echo "  INFRAESTRUCTURA OPERATIVA.                                                "
echo "  - Portal Web Intranet Corporativo: http://localhost:8082 o http://10.10.1.170"
echo "  - Visor de Logs en vivo (SRV-MON01): http://localhost:8080                "
echo "  - Gestor Visual SGBD PostgreSQL (Adminer): http://localhost:8081          "
echo "  - Panel VPN WireGuard (SRV-VPN-GW): http://localhost:51821                "
echo "  - Ejecuta './scripts/run_pruebas_tribunal.sh' para lanzar PRB-01 a PRB-11 "
echo "============================================================================"

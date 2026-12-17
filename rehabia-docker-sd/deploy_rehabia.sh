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

# Uso: ./deploy_rehabia.sh [--reset] [-y]
#   --reset  Borra contenedores Y volumenes (PostgreSQL, OpenLDAP, Samba, DHCP, backups, VPN)
#            para que se vuelvan a cargar las semillas: 150 empleados/cuentas, ppolicy, etc.
#            Sin esta opcion, si los volumenes ya existen se conservan los datos antiguos.
#   -y       No pedir confirmacion con --reset
RESET=false; ASSUME_YES=false
for arg in "$@"; do
    case "$arg" in
        --reset) RESET=true ;;
        -y|--yes) ASSUME_YES=true ;;
        *) echo "[ERROR] Opcion desconocida: $arg (use --reset y/o -y)"; exit 1 ;;
    esac
done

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

# 4b. Reinicio limpio opcional (recarga semillas de BBDD y LDAP)
if [ "$RESET" = true ]; then
    if [ "$ASSUME_YES" != true ]; then
        read -r -p "[!] --reset BORRARA todos los datos de los volumenes del proyecto. Continuar? [s/N] " ANS
        [[ "$ANS" =~ ^[sSyY]$ ]] || { echo "Cancelado."; exit 1; }
    fi
    # Los volcados llevan chattr +i: sin quitarlo, 'down -v' no puede borrar el volumen de backups
    echo "[+] Retirando el atributo inmutable de las copias para poder borrar su volumen..."
    docker exec srv-bkp01 find /backups/local_raid5 -type f -exec chattr -i {} + 2>/dev/null \
        || docker run --rm --cap-add LINUX_IMMUTABLE -v rehabia_infra_backup_raid5_repo:/b alpine:3.20 \
             sh -c 'apk add --no-cache e2fsprogs-extra >/dev/null && find /b -type f -exec chattr -i {} +' 2>/dev/null || true
    echo "[+] Eliminando contenedores, redes y volumenes previos..."
    compose down -v --remove-orphans
elif docker volume ls -q | grep -q '^rehabia_infra_pg_data$'; then
    echo "[i] Volumenes existentes detectados: se conservan los datos antiguos."
    echo "    Para cargar los datos nuevos (150 empleados/cuentas LDAP, ppolicy...) use: ./deploy_rehabia.sh --reset"
fi

# 5. Levantar todos los contenedores de la arquitectura (compilando imágenes locales)
echo "[+] Levantando infraestructura de red, servidores CPD y nodos de prueba..."
compose up -d --build

echo "[+] Esperando a que los servicios estén listos (PostgreSQL, OpenLDAP, Samba)..."
wait_for() {  # $1=descripcion $2=comando $3=timeout_s
    local t=0
    until eval "$2" >/dev/null 2>&1; do
        t=$((t+3)); [ "$t" -ge "$3" ] && { echo "    [AVISO] Tiempo agotado esperando: $1"; return 1; }
        sleep 3
    done
    echo "    [OK] $1"
}
wait_for "PostgreSQL con datos cargados" "docker exec srv-db01-sgbd psql -U postgres_admin -d rehabia_db -Atc 'select 1 from empleados limit 1'" 120 || true
wait_for "OpenLDAP con el arbol DIT" "docker exec srv-dc01-ldap ldapsearch -x -H ldap://127.0.0.1 -b ou=Sedes,dc=rehabia,dc=internal -s base dn" 180 || true
# Samba instala paquetes y sincroniza ~150 usuarios desde LDAP antes de arrancar (puede tardar 1-3 min)
wait_for "Samba SMBv3 con usuarios sincronizados" "docker logs srv-fs01-smb 2>&1 | grep -q 'Iniciando servidor Samba'" 300 || true

echo "[+] Resumen de datos cargados:"
docker exec srv-db01-sgbd psql -U postgres_admin -d rehabia_db -Atc "select '    empleados='||(select count(*) from empleados)||' pacientes='||(select count(*) from pacientes)||' citas='||(select count(*) from citas)||' facturas='||(select count(*) from facturas)" 2>/dev/null || true
echo "    cuentas LDAP: $(docker exec srv-dc01-ldap ldapsearch -x -LLL -H ldap://127.0.0.1 -b ou=Sedes,dc=rehabia,dc=internal '(objectClass=posixAccount)' dn 2>/dev/null | grep -c '^dn:')"
echo "    usuarios SMB: $(docker logs srv-fs01-smb 2>&1 | grep -o 'registrados: [0-9]*' | tail -1)"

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
echo "  - Visor de Logs en vivo (SRV-MON01): http://localhost:8080                "
echo "  - Gestor Visual SGBD PostgreSQL (Adminer): http://localhost:8081          "
echo "  - Panel VPN WireGuard (SRV-VPN-GW): http://localhost:51821                "
echo "  - Ejecuta './scripts/run_pruebas_tribunal.sh' para lanzar PRB-01 a PRB-11 "
echo "============================================================================"

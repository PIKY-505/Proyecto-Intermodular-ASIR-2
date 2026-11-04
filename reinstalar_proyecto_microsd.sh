#!/bin/bash
# ==============================================================================
# SCRIPT DE REINSTALACIÓN AUTOMATIZADA DEL PROYECTO REHABIA EN MICROSD
# Consultora: NeuTroN | Entorno: Raspberry Pi OS Lite (Debian Trixie 64-bit)
# Ubicación: /home/raven/NEST/FP/2º/PI/PI 1/MAKA/reinstalar_proyecto_microsd.sh
# ==============================================================================

set -eo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${CYAN}============================================================================${NC}"
echo -e "${CYAN}   REINSTALADOR DEL PROYECTO REHABIA EN TARJETA MICROSD (RASPBERRY PI)      ${NC}"
echo -e "${CYAN}   Consultora Tecnológica: NeuTroN | Arquitectura: ARM64 / Docker Compose   ${NC}"
echo -e "${CYAN}============================================================================${NC}"

# 1. Comprobación de privilegios de superusuario (requerido para escribir en rootfs ext4)
if [ "$(id -u)" -ne 0 ]; then
    echo -e "${RED}[ERROR] Este script requiere privilegios administrativos para escribir en el sistema de archivos de la tarjeta.${NC}"
    echo -e "${YELLOW}[+] Ejecútelo con sudo: sudo $0${NC}"
    exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$SCRIPT_DIR/rehabia-docker-sd"

# 2. Validación del directorio fuente del proyecto
if [ ! -d "$SOURCE_DIR" ]; then
    echo -e "${RED}[ERROR] No se encuentra el directorio fuente: $SOURCE_DIR${NC}"
    exit 1
fi

if [ ! -f "$SOURCE_DIR/docker-compose.yml" ] || [ ! -f "$SOURCE_DIR/deploy_rehabia.sh" ]; then
    echo -e "${RED}[ERROR] El directorio fuente no contiene los archivos esenciales del proyecto.${NC}"
    exit 1
fi

echo -e "${BLUE}[1/5] Detectando punto de montaje de la partición raíz de la microSD...${NC}"

TARGET_MOUNT=""
AUTO_MOUNTED=0

# Lista de posibles puntos de montaje activos
POSSIBLE_MOUNTS=(
    "/run/media/${SUDO_USER:-raven}/rootfs"
    "/run/media/raven/rootfs"
    "/media/${SUDO_USER:-raven}/rootfs"
    "/media/rootfs"
)

for m in "${POSSIBLE_MOUNTS[@]}"; do
    if mountpoint -q "$m" 2>/dev/null && [ -f "$m/etc/os-release" ]; then
        TARGET_MOUNT="$m"
        break
    fi
done

# Si no está montada automáticamente por el escritorio, buscar la partición de bloques
if [ -z "$TARGET_MOUNT" ]; then
    SD_PART=""
    for dev in "/dev/mmcblk0p2" "/dev/sdb2" "/dev/sdc2"; do
        if [ -b "$dev" ]; then
            SD_PART="$dev"
            break
        fi
    done

    if [ -n "$SD_PART" ]; then
        TEMP_MOUNT="/mnt/rpi_sd_rootfs_temp"
        mkdir -p "$TEMP_MOUNT"
        echo -e "${YELLOW}[+] Montando partición de sistema $SD_PART en $TEMP_MOUNT...${NC}"
        mount "$SD_PART" "$TEMP_MOUNT"
        TARGET_MOUNT="$TEMP_MOUNT"
        AUTO_MOUNTED=1
    fi
fi

if [ -z "$TARGET_MOUNT" ] || [ ! -d "$TARGET_MOUNT/etc" ]; then
    echo -e "${RED}[ERROR] No se detectó ninguna partición raíz de Raspberry Pi OS montada ni disponible.${NC}"
    echo -e "${YELLOW}[+] Asegúrese de que la tarjeta microSD esté conectada y ejecute 'lsblk' para identificar el dispositivo.${NC}"
    exit 1
fi

echo -e "${GREEN}[+] Partición raíz detectada en: $TARGET_MOUNT${NC}"

# 3. Identificación del Sistema Operativo instalado en la MicroSD
if [ -f "$TARGET_MOUNT/etc/os-release" ]; then
    OS_NAME=$(grep -E '^PRETTY_NAME=' "$TARGET_MOUNT/etc/os-release" | cut -d'=' -f2 | tr -d '"')
    DEBIAN_VER=$(cat "$TARGET_MOUNT/etc/debian_version" 2>/dev/null || echo "Desconocida")
    echo -e "${CYAN}[+] Sistema Operativo en MicroSD: ${GREEN}$OS_NAME (Debian $DEBIAN_VER - ARM64)${NC}"
fi

# 4. Limpieza de versiones previas en la tarjeta
echo -e "${BLUE}[2/5] Purgando versiones anteriores del proyecto en la tarjeta...${NC}"
rm -rf "$TARGET_MOUNT/opt/rehabia-docker"
rm -rf "$TARGET_MOUNT/home/rehabia/rehabia-docker" 2>/dev/null || true
echo -e "${GREEN}[+] Directorios residuales eliminados correctamente.${NC}"

# 5. Volcado limpio del proyecto actualizado
echo -e "${BLUE}[3/5] Desplegando el proyecto Rehabia actualizado en /opt y /home/rehabia...${NC}"
mkdir -p "$TARGET_MOUNT/opt"
cp -a "$SOURCE_DIR" "$TARGET_MOUNT/opt/rehabia-docker"

if [ -d "$TARGET_MOUNT/home/rehabia" ]; then
    cp -a "$SOURCE_DIR" "$TARGET_MOUNT/home/rehabia/rehabia-docker"
fi

# 6. Configuración estricta de permisos POSIX y propietarios
echo -e "${BLUE}[4/5] Ajustando permisos de ejecución y propietarios POSIX...${NC}"
chown -R root:root "$TARGET_MOUNT/opt/rehabia-docker"
chmod +x "$TARGET_MOUNT/opt/rehabia-docker/"*.sh \
         "$TARGET_MOUNT/opt/rehabia-docker/scripts/"*.sh \
         "$TARGET_MOUNT/opt/rehabia-docker/config/"*/*.sh 2>/dev/null || true

if [ -d "$TARGET_MOUNT/home/rehabia/rehabia-docker" ]; then
    # El usuario 'rehabia' en el sistema instalado suele tener UID 1001 o 1000
    REHABIA_UID=$(id -u rehabia 2>/dev/null || echo 1001)
    chown -R "$REHABIA_UID:$REHABIA_UID" "$TARGET_MOUNT/home/rehabia/rehabia-docker" 2>/dev/null || chown -R 1001:1001 "$TARGET_MOUNT/home/rehabia/rehabia-docker"
    chmod +x "$TARGET_MOUNT/home/rehabia/rehabia-docker/"*.sh \
             "$TARGET_MOUNT/home/rehabia/rehabia-docker/scripts/"*.sh \
             "$TARGET_MOUNT/home/rehabia/rehabia-docker/config/"*/*.sh 2>/dev/null || true
fi

echo -e "${BLUE}[5/5] Sincronizando búferes de memoria en el soporte físico (sync)...${NC}"
sync

# Desmontar si fue montado temporalmente por el script
if [ "$AUTO_MOUNTED" -eq 1 ]; then
    umount "$TARGET_MOUNT"
    rmdir "$TARGET_MOUNT"
    echo -e "${YELLOW}[+] Partición desmontada de forma segura tras la sincronización.${NC}"
fi

echo ""
echo -e "${CYAN}============================================================================${NC}"
echo -e "${GREEN}  ¡REINSTALACIÓN COMPLETADA CON ÉXITO EN LA TARJETA MICROSD!                ${NC}"
echo -e "${CYAN}============================================================================${NC}"
echo -e "  - Rutas instaladas en la MicroSD:                                         "
echo -e "    * ${YELLOW}/opt/rehabia-docker${NC} (Ruta de producción oficial de arranque)      "
echo -e "    * ${YELLOW}/home/rehabia/rehabia-docker${NC} (Copia para el usuario nominal)        "
echo -e "                                                                            "
echo -e "  - Próximos pasos en la Raspberry Pi:                                      "
echo -e "    1. Conectar la microSD a la Raspberry Pi y encenderla.                  "
echo -e "    2. Acceder por consola o SSH: ${CYAN}ssh rehabia@<IP_RASPBERRY>${NC}                 "
echo -e "    3. Iniciar el despliegue automático:                                    "
echo -e "       ${GREEN}cd /opt/rehabia-docker && sudo ./deploy_rehabia.sh${NC}                  "
echo -e "    4. Ejecutar la batería de pruebas de tribunal:                          "
echo -e "       ${GREEN}./scripts/run_pruebas_tribunal.sh${NC}                                   "
echo -e "${CYAN}============================================================================${NC}"


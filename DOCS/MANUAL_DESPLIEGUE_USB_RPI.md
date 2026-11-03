# Manual de Despliegue de Infraestructura en Almacenamiento Masivo USB (Raspberry Pi OS 64-bit)

## 1. Justificación Técnica de la Arquitectura Host y Sistema Operativo

Para la ejecución estable de la infraestructura de red y servicios de la **Clínica Rehabia** (14 contenedores Docker interconectados mediante 7 VLANs virtuales y 1 concentrador VPN WireGuard), se ha seleccionado **Raspberry Pi OS Lite (64-bit / Debian ARM64)** como sistema operativo host.

A continuación se expone la comparativa técnica que fundamenta dicha decisión frente a otras distribuciones:

| Parámetro de Evaluación | Raspberry Pi OS Lite (64-bit) | Fedora Server / IoT (ARM64) | Ubuntu Server 24.04 (ARM64) |
| :--- | :--- | :--- | :--- |
| **Consumo de Memoria RAM en Reposo** | **~65 - 85 MB** (Mínimo impacto) | ~350 - 450 MB (Alto consumo base) | ~250 - 320 MB (Moderado) |
| **Compatibilidad con Controladores BCM2711/BCM2712** | **Nativa 100%** (Árbol de dispositivos oficial) | Genérica (Requiere ajustes manuales de firmware) | Buena (Parches de Canonical) |
| **Interferencia con Espacios de Red (Namespaces)** | **Nula** (Gestión estándar con `iptables` e `iproute2`) | **Crítica** (Políticas SELinux bloquean WireGuard y sockets) | Baja (AppArmor permisivo) |
| **Eficiencia de E/S en Unidades Flash** | **Óptima** (Sin sobrecarga transaccional de SQLite) | Lenta (Gestor DNF genera bloqueos por I/O sincrónico) | Aceptable (Sobrecarga de `snapd`) |
| **Actualización de Firmware EEPROM (Arranque USB)** | **Integrada** (`rpi-eeprom-update` automático) | No soportada de forma nativa | Parcial |

```mermaid
flowchart TD
    subgraph HostArchitecture["Arquitectura de Almacenamiento USB (16.1 GB)"]
        direction TB
        P1["Partición 1: /boot/firmware (537 MB - FAT32)<br/>• Kernel ARM64 (kernel8.img / kernel_2712.img)<br/>• Firmware Oficial Broadcom (.dtb / .elf)<br/>• cmdline.txt (cgroups v2 activados)<br/>• Flags: ssh / userconf.txt"]
        P2["Partición 2: / (16.8 GB - ext4)<br/>• Sistema Operativo Base: Debian 13 Trixie / RPi OS<br/>• Proyecto: /opt/rehabia-docker y /home/rehabia/<br/>• Systemd: rehabia-firstboot.service / rehabia-stack.service<br/>• Sysctl: net.ipv4.ip_forward=1 persistente"]
    end
    P1 --> P2
```

*Figure 1: Estructura de particionado e inyección de datos en la unidad USB masiva.*

---

## 2. Características de la Unidad USB y Particionado Físico

La unidad USB conectada en `/dev/sdb` ha sido verificada y optimizada para el arranque directo:
- **Dispositivo de Bloques:** `/dev/sdb` (Capacidad física: 17.3 GB / 16.1 GiB).
- **Partición de Arranque (`/dev/sdb1`):** Montada en `/boot/firmware`. Tamaño de 537 MB, formateada en FAT32 (LBA). Contiene el cargador de arranque de Raspberry Pi, árboles de dispositivos para Raspberry Pi 3B+, 4B, 400, CM4 y Raspberry Pi 5.
- **Partición Raíz (`/dev/sdb2`):** Montada en `/`. Redimensionada al **100% del espacio disponible (16.8 GB)** en formato ext4, proporcionando más de 12.7 GB de espacio libre para imágenes Docker, volúmenes persistentes y volcados de base de datos.
- **Parámetros del Kernel (`cmdline.txt`):** Se han inyectado los parámetros `cgroup_enable=cpuset cgroup_enable=memory cgroup_memory=1` para garantizar la compatibilidad estricta con el subsistema de aislamiento de Docker.

---

## 3. Credenciales Maestras de Acceso al Sistema Host

El acceso al sistema operativo de la Raspberry Pi mediante consola local (teclado/monitor HDMI) o a través de red segura (SSH) se encuentra plenamente configurado:

| Cuenta de Usuario | Identificador (UID) | Contraseña de Acceso | Privilegios Sudo | Shell de Sistema |
| :--- | :--- | :--- | :--- | :--- |
| **`rehabia`** | `1001` | `Rehabia_Admin_2026!` | `ALL=(ALL) NOPASSWD: ALL` | `/bin/bash` |
| **`pi`** | `1000` | `Rehabia_Admin_2026!` | `ALL=(ALL) NOPASSWD: ALL` | `/bin/bash` |
| **`root`** | `0` | `Rehabia_Admin_2026!` | Superusuario Total | `/bin/bash` |

> [!IMPORTANT]
> El servicio de acceso seguro **SSH** ha sido habilitado de manera predeterminada en el puerto 22. Una vez conectada la Raspberry Pi a la red local vía cable Ethernet, es posible acceder ejecutando:
> ```bash
> ssh rehabia@<IP_ASIGNADA_RPI>
> # o alternativamente:
> ssh pi@<IP_ASIGNADA_RPI>
> ```

---

## 4. Automatización del Despliegue: Mecanismo de Arranque Desatendido

Se han programado e inyectado dos unidades de `systemd` que eliminan la necesidad de configuración manual tras encender la placa:

```mermaid
sequenceDiagram
    autonumber
    participant RPi as Raspberry Pi (Hardware)
    participant Kernel as Kernel Linux (ARM64)
    participant FB as rehabia-firstboot.service
    participant SH as setup_host.sh
    participant DP as deploy_rehabia.sh
    participant ST as rehabia-stack.service

    RPi->>Kernel: Arranque directo desde USB (/dev/sda en Pi)
    Kernel->>FB: Invocación en primer arranque (Target: multi-user)
    FB->>SH: Ejecución de setup_host.sh (Instala Docker, sysctl, módulos)
    SH-->>FB: Finalización exitosa
    FB->>DP: Ejecución de deploy_rehabia.sh (docker compose up -d)
    DP-->>FB: Inicialización de 14 contenedores + VPN Peers
    FB->>FB: Auto-desactivación del servicio de primer arranque
    Note over ST: En posteriores reinicios, sólo actúa rehabia-stack.service
```

*Figure 2: Secuencia temporal de aprovisionamiento desatendido en el primer arranque.*

### 4.1. Servicio de Primer Arranque (`rehabia-firstboot.service`)
Ubicado en `/etc/systemd/system/rehabia-firstboot.service`. Se dispara automáticamente cuando la Raspberry Pi obtiene conectividad de red:
1. Ejecuta el script `/opt/rehabia-docker/setup_host.sh`.
2. Actualiza los repositorios de paquetes e instala utilidades críticas (`curl`, `wireguard-tools`, `jq`, `dnsutils`, `iproute2`).
3. Instala el motor oficial de Docker Engine y el complemento Docker Compose.
4. Aplica las directivas de reenvío de tráfico IPv4 (`net.ipv4.ip_forward=1`).
5. Invoca el script `/opt/rehabia-docker/deploy_rehabia.sh` para iniciar los 14 contenedores.
6. Desactiva su propia unidad para no interferir en reinicios futuros.

### 4.2. Servicio de Operación Continua (`rehabia-stack.service`)
Ubicado en `/etc/systemd/system/rehabia-stack.service`. Garantiza que, ante cortes de fluido eléctrico o reinicios programados, todos los servicios de la clínica se reanuden sin intervención humana:
```bash
# Comprobar el estado del servicio
systemctl status rehabia-stack.service

# Parar la infraestructura
sudo systemctl stop rehabia-stack.service

# Reiniciar la infraestructura
sudo systemctl restart rehabia-stack.service
```

---

## 5. Ubicación y Estructura del Proyecto en el Host

El proyecto completo se encuentra replicado en dos ubicaciones de conveniencia:
- **Ruta de Producción del Sistema:** `/opt/rehabia-docker/`
- **Ruta del Perfil de Usuario:** `/home/rehabia/rehabia-docker/`

Estructura de archivos desplegada:
```text
/opt/rehabia-docker/
├── .env                              # Variables de entorno y contraseñas maestras
├── docker-compose.yml                # Definición de 14 contenedores y 7 VLANs
├── deploy_rehabia.sh                 # Script orquestador del stack y clientes VPN
├── setup_host.sh                     # Script de aprovisionamiento del host Debian
├── config/                           # Ficheros de configuración inmutables
│   ├── backup/                       # Scripts RPO/RTO y simulacro de recuperación
│   ├── dhcp/                         # Directivas ISC-DHCP y reservas MAC
│   ├── dns/                          # Zonas directa e inversa de BIND9
│   ├── firewall/                     # Reglas de filtrado perimetral nftables
│   ├── ldap/                         # Estructura DIT y directivas de contraseñas
│   ├── postgres/                     # Esquema 3FN (16 tablas), RBAC y seed
│   ├── samba/                        # Fichero smb.conf y permisos POSIX
│   └── web/                          # Código del Portal Web Intranet
├── DOCS/                             # Repositorio centralizado de documentación y manuales
│   ├── GUIA_ACCESO_LOCALHOST.md      # Guía de servicios locales y comandos NUKE
│   ├── REGISTRO_CAMBIOS_DESPLIEGUE.md# Bitácora histórica de resolución de incidencias
│   └── MANUAL_DESPLIEGUE_USB_RPI.md  # Este manual
└── scripts/
    └── run_pruebas_tribunal.sh       # Suite automatizada de evidencias (PRB-01 a PRB-11)
```

---

## 6. Inventario de Puertos y Servicios Web Accesibles

Una vez iniciado el sistema, los siguientes servicios se encontrarán expuestos en la dirección IP asignada a la Raspberry Pi (o vía `localhost` si se navega localmente):

| Servicio / Rol | Contenedor | Puerto Host | URL de Acceso | Credenciales de Prueba |
| :--- | :--- | :--- | :--- | :--- |
| **Portal Web Intranet** | `srv-web01-portal` | `80/TCP` | `http://<IP_RPI>:80` | Acceso libre corporativo |
| **Consola de Logs en Vivo** | `srv-mon01-logs` | `8080/TCP` | `http://<IP_RPI>:8080` | Acceso libre de auditoría |
| **Gestor SGBD PostgreSQL (Adminer)** | `srv-db-adminer` | `8081/TCP` | `http://<IP_RPI>:8081` | Servidor: `srv-db01-sgbd`<br/>Usuario: `postgres_admin`<br/>Clave: `Rehabia_DB_Master_2026!` |
| **Panel Concentrador WireGuard** | `srv-vpn-gw` | `51821/TCP` | `http://<IP_RPI>:51821` | Contraseña: `Rehabia_VPN_2026!` |
| **Servidor de Ficheros CIFS/SMBv3** | `srv-fs01-smb` | `445/TCP` | `smb://<IP_RPI>/` | `mruiz_rec` / `Password_Rec_2026!` |
| **Directorio LDAP Seguro** | `srv-dc01-ldap` | `389/TCP`, `636/TCP`| `ldap://<IP_RPI>:389` | `cn=admin,dc=rehabia,dc=internal`<br/>Clave: `Rehabia_LDAP_Admin_2026!` |

---

## 7. Ejecución de la Batería de Pruebas del Tribunal

Para reproducir ante el tribunal las 11 pruebas técnicas de conformidad que certifican el aislamiento inter-VLAN, la segregación de privilegios RBAC y los simulacros de recuperación ante desastres:

```bash
cd /opt/rehabia-docker
sudo ./scripts/run_pruebas_tribunal.sh
```

La suite ejecutará automáticamente:
- **`[PRB-01]`**: Demostración de bloqueo de escaneo Nmap desde la red de invitados (`VLAN 99`) hacia el CPD (`VLAN 20`).
- **`[PRB-02]`**: Resolución DNS interna contra `SRV-DC01` y consulta DIT a OpenLDAP.
- **`[PRB-03]`**: Rechazo de acceso a carpetas confidenciales de Dirección vía SMBv3 por personal no autorizado.
- **`[PRB-04]`**: Cumplimiento del principio de mínimo privilegio en PostgreSQL (restricción RGPD a historiales clínicos).
- **`[PRB-05]`**: Simulacro de *Disaster Recovery* con verificación de RTO inferior a 4 horas.
- **`[PRB-06] a [PRB-11]`**: Conmutación de redundancia WAN, asignaciones dinámicas DHCP y sincronización horaria.

---

## 8. Utilización de la Herramienta Gráfica Raspberry Pi Imager

En la estación de trabajo de desarrollo (Fedora Linux) se ha completado la instalación de la aplicación oficial **Raspberry Pi Imager** (`org.raspberrypi.rpi-imager` v2.0.12 en formato Flatpak). 

Si en el futuro se requiriese generar una nueva unidad flash desde cero:

```bash
# Lanzar la aplicación gráfica desde el terminal o el lanzador de aplicaciones del sistema
flatpak run org.raspberrypi.rpi-imager
```

Pasos operativos recomendados en el asistente gráfico:
1. **Dispositivo:** Seleccionar *Raspberry Pi 4* o *Raspberry Pi 5*.
2. **Sistema Operativo:** Seleccionar *Raspberry Pi OS (other)* &rarr; *Raspberry Pi OS Lite (64-bit)*.
3. **Almacenamiento:** Seleccionar la unidad USB correspondiente (ej. `/dev/sdb`).
4. **Opciones avanzadas (Engranaje de ajustes):**
   - Habilitar SSH mediante contraseña.
   - Definir usuario `rehabia` con contraseña `Rehabia_Admin_2026!`.
   - Fijar zona horaria en `Europe/Madrid`.
5. Ejecutar la escritura (*Write*). Una vez concluida, basta con copiar el contenido de la carpeta [`rehabia-docker-usb/`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/rehabia-docker-usb/) en `/opt/rehabia-docker/` para disponer de la réplica exacta.

---

## 9. Actualización Técnica del Despliegue ARM64 (Noviembre 2026)

Tras la auditoría de compatibilidad de servicios sobre Raspberry Pi OS 64-bit, se han integrado las siguientes mejoras estructurales en el repositorio:
1. **Compilación Nativa de BIND9:** Se solventó el error `exec format error` construyendo una imagen Debian Trixie nativa ARM64 (`rehabia/bind9:9.20-arm64`) mediante [`config/dns/Dockerfile`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/rehabia-docker/config/dns/Dockerfile), incorporando control de acceso estricto y DNSSEC.
2. **Volúmenes Versionados en OpenLDAP:** Se añadieron aserciones de variables en Compose (`${VAR:?error}`) y se migraron los montajes a `ldap_data_v2` y `ldap_config_v2`, garantizando que el árbol DIT (`01-rehabia-dit.ldif`) se inicialice sin errores de variables vacías, preservando los datos previos.
3. **Exclusión de Direcciones en DHCP:** Los rangos dinámicos en `config/dhcp/dhcpd.conf` excluyen las IPs `10.10.1.75` (Recepción) y `10.10.0.15` (Clínica) para evitar colisiones con los clientes de prueba estáticos.
4. **Simulacro de Recuperación Aislado:** El script de simulacro de recuperación ante desastres (`restore_drill.sh`) descifra el volcado AES-256 en una base de datos temporal de pruebas (`rehabia_drill_db`), validando la integridad sin borrar tablas de la base de datos de producción.

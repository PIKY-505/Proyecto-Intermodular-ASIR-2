# Resumen Técnico y Guía Rápida del Proyecto: Clínica Rehabia (USB / MicroSD y Docker)

## 1. Resumen General del Proyecto

El objetivo de este proyecto es simular y ejecutar la infraestructura informática completa de una clínica médica (**Clínica Rehabia**, con 4 sedes y 150 empleados) dentro de un único dispositivo físico de bajo coste: una **Raspberry Pi**, funcionando de manera autónoma desde una **tarjeta MicroSD** o **memoria USB**.

Para lograr que múltiples servidores, redes y equipos cliente convivan en un único equipo sin interferir entre sí, se ha empleado la tecnología de contenedores **Docker**, orquestada mediante **Docker Compose**.

---

## 2. El Almacenamiento: Preparación y Ajustes del Medio (USB / MicroSD)

Para albergar tanto el sistema operativo base como los contenedores del proyecto, el soporte de almacenamiento (MicroSD o USB) se estructura y optimiza específicamente para cargas de servidor.

### 2.1. Estructura de Particiones en el Dispositivo

| Partición | Formato | Tamaño | Función y Contenido Principal |
| :--- | :--- | :--- | :--- |
| **Partición 1** (`/boot/firmware`) | FAT32 | 537 MB | Contiene el gestor de arranque (bootloader), el kernel oficial de Raspberry Pi OS (64 bits) y los controladores de la placa. |
| **Partición 2** (`/`) | ext4 | Resto del disco (~14-16 GB) | Partición del sistema raíz. Alberga el sistema operativo (Debian ARM64), el motor Docker y la carpeta completa del proyecto con más de 12 GB libres. |

### 2.2. Modificaciones Clave Aplicadas al Sistema Operativo Host
- **Activación de Cgroups v2:** Se añadieron los parámetros `cgroup_enable=cpuset cgroup_enable=memory cgroup_memory=1` en el archivo de arranque `cmdline.txt` para permitir que Docker controle la memoria y CPU de los contenedores.
- **Acceso Remoto Inmediato:** Se habilitó el servicio **SSH** de forma predeterminada mediante la presencia del archivo `/boot/firmware/ssh` para conectar un cable de red y acceder directamente sin monitor ni teclado externo.
- **Reenvío de Red del Kernel:** Se fijó `net.ipv4.ip_forward = 1` en el sistema para que el firewall pueda enrutar tráfico entre las distintas redes internas.
- **Usuarios y Permisos:** Se crearon las cuentas de administración local con permisos `sudo` sin contraseña:
  - Usuario principal: `rehabia` (Contraseña: `Rehabia_Admin_2026!`).
  - Usuario de compatibilidad: `pi` (Contraseña: `Rehabia_Admin_2026!`).

---

## 3. La Infraestructura de Red y Servidores en Docker

La solución levanta un total de **14 contenedores independientes**, interconectados mediante **7 redes virtuales (VLANs)** que imitan la topología de una red corporativa real.

### 3.1. Inventario de Contenedores y Roles Asignados

| Contenedor | Red / VLAN Interna | IP Privada | Puerto Host | Función Explicada |
| :--- | :--- | :--- | :--- | :--- |
| **`srv-fw01-ngfw`** | Conectado a todas las VLANs | 10.10.X.1 | N/A | **Firewall Perimetral y Router:** Aplica reglas mediante `nftables`. Aísla la red de invitados y bloquea accesos no autorizados a los servidores. |
| **`srv-dc01-dns`** | VLAN 20 (Servidores) | 10.10.1.162 | `5354` | **Servidor DNS (BIND9 ARM64 Nativo):** Construido localmente sobre Debian Trixie (`rehabia/bind9:9.20-arm64`). Resuelve nombres internos (`srv-db01.rehabia.internal`) con ACLs y DNSSEC. |
| **`srv-dc01-dhcp`** | VLAN 20, 50, 60 | 10.10.1.164 | N/A | **Servidor DHCP:** Reparte IPs dinámicas y reservas MAC (Pull Printing). Rangos ajustados (`10.10.0.16-120` y `10.10.1.76-89`) para evitar colisiones con clientes fijos. |
| **`srv-dc01-ldap`** | VLAN 20 (Servidores) | 10.10.1.163 | `389`, `636` | **Directorio Corporativo (OpenLDAP):** Almacena identidades, OUs y grupos POSIX (`dc=rehabia,dc=internal`). Opera sobre volúmenes limpios versionados (`ldap_data_v2`). |
| **`srv-db01-sgbd`** | VLAN 20 (Servidores) | 10.10.1.165 | `5432` | **Base de Datos Principal (PostgreSQL 16):** Contiene las 16 tablas del sistema de la clínica (citas, historiales, cobros) con seguridad RBAC y triggers 3FN. |
| **`srv-db-adminer`** | VLAN 20 (Servidores) | Dinámica | `8081` | **Interfaz Web de Base de Datos:** Panel visual accesible por navegador para consultar y gestionar tablas y datos de PostgreSQL. |
| **`srv-fs01-smb`** | VLAN 20 (Servidores) | 10.10.1.166 | `445` | **Servidor de Ficheros (Samba / SMBv3):** Carpetas compartidas en red con permisos estrictos por departamento y bloqueo anti-ransomware de ejecutables (`veto files`). |
| **`srv-bkp01`** | VLAN 20 (Servidores) | 10.10.1.167 | N/A | **Servidor de Copias de Seguridad:** Gestiona respaldos 3-2-1 cifrados en AES-256 (`.gpg`) y simulacros de recuperación no destructivos sobre base aislada (`rehabia_drill_db`). |
| **`srv-web01-portal`**| VLAN 20 (Servidores) | 10.10.1.170 | `80` | **Portal Intranet (Nginx):** Página web principal corporativa de bienvenida de la clínica. |
| **`srv-mon01-logs`** | VLAN 20 (Servidores) | Dinámica | `8080` | **Monitor de Registros (Dozzle):** Interfaz web que muestra en tiempo real los registros (*logs*) de todos los contenedores en marcha. |
| **`srv-vpn-gw`** | Subred VPN | 10.10.250.1 | `51820`, `51821` | **Concentrador VPN (WireGuard + Panel Web):** Permite el teletrabajo seguro cifrando la conexión de médicos y directivos externos. |
| **`client-vlan50-recepcion`** | VLAN 50 (Recepción) | 10.10.1.75 | N/A | **Cliente de Prueba de Recepción:** Simula un puesto de mostrador para validar accesos a citas, facturas y carpetas departamentales. |
| **`client-vlan60-clinica`** | VLAN 60 (Consulta) | 10.10.0.15 | N/A | **Cliente de Prueba Clínico:** Simula el equipo de un fisioterapeuta para validar consultas DNS, LDAP e historiales médicos. |
| **`client-vlan99-guest`** | VLAN 99 (Invitados) | 10.10.0.140 | N/A | **Cliente de Prueba de Invitados:** Simula el móvil de un paciente para verificar que el firewall le bloquea el acceso a los datos médicos. |

---

## 4. El Proceso de Automatización (Cero Intervención Manual)

Para que el sistema no requiera configuración por comandos cada vez que se enciende la placa, se han integrado dos mecanismos automáticos con `systemd`:

### 4.1. Primer Encendido (*First Boot*)
1. La Raspberry Pi detecta el medio de almacenamiento y carga el kernel ARM64.
2. Se activa automáticamente el servicio `rehabia-firstboot.service`.
3. Se ejecuta el script `setup_host.sh`: actualiza paquetes, descarga e instala el motor Docker oficial y aplica las reglas del kernel.
4. Se ejecuta el script `deploy_rehabia.sh`: descarga las imágenes de Docker, levanta los 14 contenedores y crea los perfiles de acceso VPN en WireGuard.
5. El servicio de primer encendido se desactiva a sí mismo para no repetir la instalación en el futuro.

### 4.2. Reinicios Habituales (*Reboots*)
- En cualquier apagado o reinicio posterior, actúa el servicio `rehabia-stack.service`.
- Este servicio arranca inmediatamente los contenedores en segundo plano, garantizando que todos los servicios web y de red estén listos en menos de 20 segundos.

---

## 5. Guía Rápida para Demostraciones y Pruebas

### 5.1. Enlaces y Accesos a los Servicios Web
Desde cualquier navegador web conectado a la misma red (o en local):

| Servicio                       | Dirección URL / Protocolo | Credenciales de Acceso                                                                                                            |
| :--------------------------------- | :------------------------ | :-------------------------------------------------------------------------------------------------------------------------------- |
| **Portal Web Corporativo**         | `http://<IP_RPI>:8082`    | Acceso libre (sin credenciales)                                                                                                   |
| **Visor de Logs en Vivo**          | `http://<IP_RPI>:8080`    | Acceso libre (sin credenciales)                                                                                                   |
| **Gestor Visual SGBD (Adminer)**   | `http://<IP_RPI>:8081`    | Servidor: `srv-db01-sgbd`<br/>Usuario: `postgres_admin`<br/>Contraseña: `Rehabia_DB_Master_2026!`<br/>Base de Datos: `rehabia_db` |
| **Panel de Gestión VPN WireGuard** | `http://<IP_RPI>:51821`   | Contraseña: `Rehabia_VPN_2026!`                                                                                                   |
| **Servidor de Ficheros SMBv3 (Samba)** | `smb://<IP_RPI>/` ó `\\<IP_RPI>\` | **Dirección:** `lmartin` / `Password_Dir_2026!`<br/>**Administración:** `jortiz_adm` / `Password_Adm_2026!`<br/>**Recepción:** `mruiz_rec` / `Password_Rec_2026!`<br/>**Fisioterapia:** `agarcia_fisio` / `Password_Clin_2026!` |

### 5.2. Ejecución de la Batería Oficial de Pruebas
Para demostrar a los profesores el correcto funcionamiento de toda la seguridad y el aislamiento:

1. Acceder por consola o terminal a la Raspberry Pi.
2. Situarse en la carpeta del proyecto:
   ```bash
   cd /opt/rehabia-docker
   ```
3. Ejecutar el script automatizado de evidencias:
   ```bash
   sudo ./scripts/run_pruebas_tribunal.sh
   ```
4. El script ejecutará en pantalla las 11 pruebas técnicas (`PRB-01` a `PRB-11`), demostrando:
   - Que un usuario en la red de invitados no puede escanear ni atacar los servidores médicos.
   - Que el personal de recepción no puede leer los historiales clínicos protegidos por el RGPD.
   - Que los respaldos inmutables se recuperan en caso de fallo crítico en menos de 4 horas.

### 5.3. Comandos de Comprobación y Diagnóstico en Vivo
A continuación se indican los comandos más útiles para verificar el estado de la arquitectura durante la demostración:

| Acción a Comprobar | Comando a Ejecutar | Qué Demuestra |
| :--- | :--- | :--- |
| **Estado de los Contenedores** | `docker compose ps` | Muestra los 14 contenedores con estado "Up" y puertos vinculados. |
| **Consumo de CPU y Memoria RAM**| `docker stats --no-stream` | Demuestra que los 14 contenedores consumen menos de 1.5 GB de RAM combinados. |
| **Reglas del Firewall** | `docker exec srv-fw01-ngfw nft list ruleset` | Muestra las cadenas `forward`, `input` y los contadores de paquetes bloqueados. |
| **Tablas de la Base de Datos** | `docker exec srv-db01-sgbd psql -U postgres_admin -d rehabia_db -c "\dt"` | Lista las 16 tablas del modelo relacional en tercera forma normal (3FN). |
| **Árbol de Usuarios LDAP** | `docker exec srv-dc01-ldap ldapsearch -x -b "dc=rehabia,dc=internal" dn` | Imprime todos los usuarios y unidades organizativas (OUs) creados. |
| **Resolución DNS Interna** | `docker exec client-vlan60-clinica nslookup srv-db01.rehabia.internal 10.10.1.162` | Valida que BIND9 ARM64 resuelve los FQDNs corporativos hacia el CPD. |
| **Rutas de Red de un Cliente** | `docker exec client-vlan60-clinica ip route` | Muestra que el tráfico de los fisioterapeutas viaja a través del firewall (`10.10.0.1`). |
| **Repositorio Copias 3-2-1** | `docker exec srv-bkp01 ls -lh /backups/local_raid5` | Certifica la presencia de copias inmutables cifradas con AES-256 (`.gpg`). |
| **Ver Logs de un Servicio** | `docker compose logs -f srv-db01-sgbd` | Sigue en directo las transacciones y conexiones a la base de datos. |

### 5.2. Reinstalación Rápida del Proyecto en la MicroSD
Si conectas la tarjeta microSD a tu ordenador portátil y deseas volcar la versión limpia y actualizada de todo el proyecto sin tocar el sistema operativo:
```bash
sudo ./reinstalar_proyecto_microsd.sh
```
El script detecta la partición montada, purga los ficheros antiguos de `/opt` y `/home/rehabia`, copia la versión actualizada y ajusta los permisos y ejecutables automáticamente.

---

## 6. Acceso a los Paneles Web y el Dilema de "Localhost"

### 6.1. ¿Qué es `localhost` y por qué no hay Chrome/Firefox en la Raspberry Pi?
- `localhost` (IP `127.0.0.1`) significa literalmente "este mismo equipo".
- En sistemas de servidor como **Raspberry Pi OS Lite**, **no existe interfaz gráfica** (no hay ventanas, escritorio ni ratón) con el fin de ahorrar 500-800 MB de memoria RAM que se reservan para la base de datos y los servicios.
- Por tanto, no se puede hacer doble clic en Chrome dentro de la Raspberry Pi porque no hay entorno de ventanas instalado.

### 6.2. ¿Es viable probar los servicios desde dentro de la Raspberry Pi?
**Sí, es totalmente viable mediante línea de comandos (CLI):**
- Se pueden realizar peticiones de prueba inmediatas con `curl`:
  ```bash
  # Probar el portal web (puerto 8082 o IP fija 10.10.1.170):
  curl -I http://localhost:8082
  curl -I http://10.10.1.170

  # Probar el visor de logs:
  curl -I http://localhost:8080

  # Probar Adminer:
  curl -I http://localhost:8081
  ```
- Si se desea navegar interactivamente desde la consola de la Raspberry Pi, se puede instalar un navegador web de texto:
  ```bash
  sudo apt install lynx -y
  lynx http://localhost:8082
  ```

### 6.3. Las Dos Formas Cómodas de Abrir las Webs desde tu Portátil / PC

Para ver los paneles web con gráficos completos, botones y ratón, se accede desde el ordenador portátil conectado a la misma red:

#### Método A: Acceso Directo por la IP de la Raspberry Pi (Recomendado)
1. En la consola de la Raspberry Pi, consulta su dirección IP en la red local ejecutando:
   ```bash
   hostname -I
   ```
   *(Ejemplo de resultado: `192.168.1.55`)*.
2. Abre cualquier navegador (Chrome, Firefox) en tu portátil y escribe:
   - `http://192.168.1.55:80` &rarr; Portal Intranet
   - `http://192.168.1.55:8080` &rarr; Dozzle (Logs)
   - `http://192.168.1.55:8081` &rarr; Adminer (Base de Datos)
   - `http://192.168.1.55:51821` &rarr; WireGuard VPN

#### Método B: El Truco del Túnel SSH (Para usar literalmente "localhost" en tu portátil)
Si prefieres escribir `localhost` en el navegador de tu portátil como si la Raspberry Pi estuviese dentro de tu propio ordenador:
1. Desde el terminal de tu portátil, abre la conexión SSH creando un túnel de puertos:
   ```bash
   ssh -L 8082:localhost:8082 -L 8080:localhost:8080 -L 8081:localhost:8081 -L 51821:localhost:51821 rehabia@<IP_RPI>
   ```
2. Mantén esa ventana de terminal abierta.
3. Abre el navegador de tu portátil y escribe:
   - `http://localhost:8082` &rarr; Se abrirá el Portal Web de la Raspberry Pi.
   - `http://localhost:8080` &rarr; Se abrirá el Dozzle de la Raspberry Pi.
   - `http://localhost:8081` &rarr; Se abrirá el Adminer de la Raspberry Pi.
   - `http://localhost:51821` &rarr; Se abrirá el WireGuard de la Raspberry Pi.

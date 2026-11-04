# REGISTRO TÉCNICO DE MODIFICACIONES Y DEPURACIÓN DE LA INFRAESTRUCTURA CONTENERIZADA

## 1. Objeto y Alcance del Documento
El presente documento tiene por objeto detallar exhaustivamente la totalidad de modificaciones, ajustes de compatibilidad, correcciones de red, integración de interfaces web y pruebas técnicas realizadas sobre los archivos originales del repositorio de despliegue automatizado de la infraestructura para la **Clínica Rehabia** (`rehabia-docker-infra`). 

Las modificaciones solventan fallos críticos de orquestación, colisiones de direccionamiento IP en pasarelas VPN, bloqueos por políticas SELinux, incompatibilidad de arquitecturas, enrutamiento entre puentes de red y restricciones de acceso, incorporando además nuevas herramientas gráficas en `localhost` y una batería extendida de validación técnica (PRB-01 a PRB-11).

---

## 2. Modificaciones en el Fichero de Orquestación (`docker-compose.yml`)

### 2.1. Reasignación de Puertos de Enlace DNS Externo
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L51-L53) (Servicio `srv-dc01-dns`).
- **Estado Original:**
  ```yaml
  ports:
    - "5353:53/udp"
    - "5353:53/tcp"
  ```
- **Estado Modificado:**
  ```yaml
  ports:
    - "5354:53/udp"
    - "5354:53/tcp"
  ```
- **Justificación Técnica:** El puerto host `5353/UDP` se encuentra reservado por el estándar mDNS (Multicast DNS) y es ocupado por servicios del sistema anfitrión (Spotify y Chrome), produciendo el error `bind: address already in use`. La migración al puerto `5354` permite la verificación externa del servicio BIND9 sin perturbar el puerto estándar `53/UDP` interno en la VLAN 20 (`10.10.1.162`).

### 2.2. Etiquetado y Banderas de Compatibilidad SELinux en Volúmenes
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml) (Servicios `srv-fw01-ngfw`, `srv-dc01-dns`, `srv-dc01-dhcp`, `srv-dc01-ldap`, `srv-db01-sgbd`, `srv-fs01-smb`, `srv-bkp01`).
- **Estado Original:** Montajes simples de volumen sin modificadores de seguridad SELinux.
- **Estado Modificado:** Adición de las banderas `:ro,z` y `:rw,z` en todos los enlaces de ficheros y directorios locales.
- **Justificación Técnica:** En distribuciones con SELinux en modo restrictivo (*Enforcing*), los procesos que se ejecutan bajo usuarios no privilegiados (UID `70` para PostgreSQL, UID `101` para BIND9) sufren denegación de acceso DAC/MAC al no poseer el contexto `container_file_t`. La bandera `z` instruye al demonio Docker a aplicar y compartir el contexto de seguridad necesario.

### 2.3. Corrección de Arquitectura y Nivel de Registro en OpenLDAP
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L85-L108) (Servicio `srv-dc01-ldap`).
- **Estado Original:**
  ```yaml
  platform: linux/arm64
  command: ["--copy-service", "--loglevel", "stats"]
  ```
- **Estado Modificado:**
  ```yaml
  command: ["--copy-service", "--loglevel", "info"]
  ```
- **Justificación Técnica:** La directiva `platform: linux/arm64` forzaba emulación QEMU en sistemas anfitriones x86_64, degradando el rendimiento. Asimismo, la imagen `osixia/openldap:1.5.0` rechaza el valor `stats` para el argumento `-l/--loglevel` (únicamente admite `none`, `error`, `warning`, `info`, `debug`, `trace`), provocando la terminación inmediata del contenedor.

### 2.4. Exención de Etiquetado de Seguridad en el Acceso al Socket de Docker
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L228-L230) (Servicio `srv-mon01-logs`).
- **Estado Original:** Servicio sin directiva `security_opt`.
- **Estado Modificado:**
  ```yaml
  security_opt:
    - label:disable
  ```
- **Justificación Técnica:** El visor de registros Dozzle requiere comunicación directa con el socket de control de Docker (`/var/run/docker.sock`). Bajo SELinux *Enforcing*, el acceso era bloqueado. La desactivación del confinamiento de etiqueta para este contenedor permite la captura en vivo de las trazas de auditoría.

### 2.5. Resolución de Conflicto de Direccionamiento IP en Pasarela VPN WireGuard
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L190-L220) (Servicio `srv-vpn-gw`) y Red `vpn_roadwarrior`.
- **Estado Original:** La red puente `vpn_roadwarrior` utilizaba la subred `10.10.250.0/24` con puerta de enlace `10.10.250.1` e IP de contenedor `10.10.250.2`. Al inicializarse `wg-easy`, el túnel `wg0` reclamaba `10.10.250.1/24`, provocando una colisión directa con la interfaz de enlace del anfitrión y reseteando las conexiones TCP entrantes al panel web (`http://localhost:51821`).
- **Estado Modificado:** 
  1. Se reasignó la red de tránsito `vpn_roadwarrior` al segmento `10.10.251.0/24` (gateway `10.10.251.1`, contenedor `10.10.251.2`, interfaz cortafuegos `10.10.251.254`).
  2. El túnel WireGuard `wg0` preserva de forma limpia el direccionamiento del pool de clientes de teletrabajo `10.10.250.x` (`10.10.250.0/24`).
  3. Se incluyó la redirección automática hacia `/usr/sbin/iptables-nft` para plena interoperabilidad con el subsistema `nftables`.
- **Justificación Técnica:** Erradica la colisión de capa 3 entre el adaptador virtual `eth0` y la interfaz criptográfica `wg0`, permitiendo el acceso ininterrumpido a la interfaz web de gestión en `http://localhost:51821`.

### 2.6. Incorporación de Nuevos Servicios Web (Portal Intranet y Adminer SGBD)
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L238-L270) (Servicios `srv-web01-portal` y `srv-db-adminer`).
- **Estado Original:** Solo existían publicados los servicios de registro Dozzle y pasarela WireGuard.
- **Estado Modificado:** 
  1. Se incorporó `srv-web01-portal` (Nginx en puerto 80) para proporcionar un cuadro de mando corporativo con enlaces a todas las consolas web y documentación interactiva.
  2. Se incorporó `srv-db-adminer` (Adminer en puerto 8081) conectado directamente a `srv-db01-sgbd` (`10.10.1.165:5432`) para visualización y gestión relacional de las 16 tablas relacionales.

### 2.7. Enrutamiento Híbrido y Acceso WAN en Nodos Cliente de Prueba
- **Archivo Afectado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml#L272-L320) (Servicios `client-vlan99-guest`, `client-vlan50-recepcion`, `client-vlan60-clinica`).
- **Estado Original:** Sustitución de la puerta de enlace por defecto (`ip route replace default via <fw_ip>`) antes de la instalación de paquetes.
- **Estado Modificado:** Conservación de la ruta predeterminada de salida a Internet y configuración de rutas estáticas específicas para las subredes corporativas hacia la IP de interfaz del cortafuegos (`srv-fw01-ngfw`).
- **Justificación Técnica:** El cortafuegos perimetral actúa como enrutador entre VLANs corporativas sin traslación NAT hacia redes públicas externas. Reemplazar la ruta predeterminada impedía la descarga de paquetes en Alpine (`nmap`, `psql`, `smbclient`, `ldapsearch`).

---

## 3. Modificaciones en Scripts de Despliegue (`deploy_rehabia.sh`)

- **Archivo Afectado:** [`deploy_rehabia.sh`](/rehabia-docker/deploy_rehabia.sh).
- **Estado Original:** Invocación estándar de `sysctl net.ipv4.ip_forward=1` y despliegue simple.
- **Estado Modificado:**
  ```bash
  sudo sysctl -w net.ipv4.ip_forward=1 >/dev/null
  sudo sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
  sudo sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true
  sudo sysctl -w net.bridge.bridge-nf-call-arptables=0 >/dev/null 2>&1 || true
  sudo modprobe iptable_nat 2>/dev/null || true
  sudo modprobe ip_tables 2>/dev/null || true
  sudo modprobe wireguard 2>/dev/null || true
  ```
- **Justificación Técnica:**
  1. **Filtrado en Puentes Linux:** Por defecto, `bridge-nf-call-iptables=1` entrega las tramas de capa 2 en puentes locales al subsistema `iptables` del host. Al comunicarse contenedores situados en puentes Docker distintos a través del cortafuegos, las cadenas `DOCKER-ISOLATION` descartaban los paquetes IP. Establecer el valor en `0` permite la libre conmutación hacia las interfaces del cortafuegos.
  2. **Garantía DAC y MAC:** Se asegura que todo fichero de configuración disponga de permisos de lectura global y el tipo de contexto SELinux requerido.

---

## 4. Modificaciones en el Cortafuegos Perimetral (`nftables.conf`)

- **Archivo Afectado:** [`config/firewall/nftables.conf`](/rehabia-docker/config/firewall/nftables.conf).
- **Estado Original:** Ausencia de cadena NAT y definición estricta de subred VPN única.
- **Estado Modificado:**
  1. Definición compartida: `define NET_VPN_RW = { 10.10.250.0/24, 10.10.251.0/24 }`.
  2. Inclusión de la cadena `postrouting` con directiva `masquerade`:
  ```nft
      chain postrouting {
          type nat hook postrouting priority srcnat; policy accept;
          masquerade
      }
  ```
- **Justificación Técnica:** Garantiza el retorno simétrico bidireccional de respuestas para paquetes enrutados inter-VLAN hacia el cortafuegos.

---

## 5. Modificaciones en Almacenamiento y Directorio de Identidades

### 5.1. Compatibilidad de Auditoría VFS y Protección Anti-Ransomware en Samba SMBv3
- **Archivo Afectado:** [`config/samba/smb.conf`](/rehabia-docker/config/samba/smb.conf).
- **Estado Original:** La directiva `full_audit:success` utilizaba nombres de operaciones no soportados en Samba 4.19 (`opendir`, `unlink`), provocando el fallo de conexión `NT_STATUS_UNSUCCESSFUL`.
- **Estado Modificado:**
  1. Se ajustó la directiva a `full_audit:success = connect disconnect` y `full_audit:failure = connect`.
  2. Se añadieron las directivas de protección contra ransomware `veto files = /*.exe/*.bat/*.cmd/*.ps1/` y `delete veto files = yes` en el recurso `Recepcion_Citas`.
- **Justificación Técnica:** Restablece la operatividad del servidor SMBv3 y bloquea de manera automática la subida de ejecutables maliciosos.

### 5.2. Flexibilización en el Script de Arranque de Copias de Seguridad
- **Archivo Afectado:** [`config/backup/entrypoint.sh`](/rehabia-docker/config/backup/entrypoint.sh#L6).
- **Estado Original:** `chmod +x /usr/local/bin/backup_321.sh /usr/local/bin/restore_drill.sh`.
- **Estado Modificado:** `chmod +x /usr/local/bin/backup_321.sh /usr/local/bin/restore_drill.sh 2>/dev/null || true`.
- **Justificación Técnica:** Evita la terminación forzada del contenedor ante sistemas de ficheros montados en modo solo lectura (`:ro,z`).

### 5.3. Incorporación de Política de Lectura en OpenLDAP
- **Archivo Creado:** [`config/ldap/ldif/02-acl-readonly.ldif`](/rehabia-docker/config/ldap/ldif/02-acl-readonly.ldif).
- **Contenido:**
  ```ldif
  dn: olcDatabase={1}mdb,cn=config
  changetype: modify
  replace: olcAccess
  olcAccess: {0}to * by dn.exact=gidNumber=0+uidNumber=0,cn=peercred,cn=external,cn=auth manage by * break
  olcAccess: {1}to attrs=userPassword,shadowLastChange by self write by dn="cn=admin,dc=rehabia,dc=internal" write by anonymous auth by * none
  olcAccess: {2}to * by self read by dn="cn=admin,dc=rehabia,dc=internal" write by * read
  ```
- **Justificación Técnica:** Concede permisos de lectura anónima sobre el árbol DIT a los clientes corporativos para la resolución de grupos POSIX.

---

## 6. Ampliación de la Batería de Pruebas de Tribunal (`run_pruebas_tribunal.sh`)

- **Archivo Afectado:** [`scripts/run_pruebas_tribunal.sh`](/rehabia-docker/scripts/run_pruebas_tribunal.sh).
- **Estado Original:** 5 pruebas iniciales (PRB-01 a PRB-05).
- **Estado Modificado:** Ampliación a **11 pruebas técnicas automatizadas** (PRB-01 a PRB-11):
  - **PRB-01:** Aislamiento Inter-VLAN (VLAN 99 Invitados &rarr; Servidores CPD).
  - **PRB-02:** Resolución DNS Interna (BIND9) y Consulta de Grupos POSIX (OpenLDAP).
  - **PRB-03:** Mínimo Privilegio en Servidor SMBv3 (Recepción denegada en Dirección).
  - **PRB-04:** Segregación de Roles RGPD e Integridad en SGBD (PostgreSQL 16).
  - **PRB-05:** Simulacro de Disaster Recovery y Restauración Inmutable (&lt; 4 Horas RTO).
  - **PRB-06:** Aislamiento Perimetral de IoT Médico y VoIP (VLAN 70 en Cortafuegos).
  - **PRB-07:** Resolución Inversa DNS (Zona PTR `db.10.10`) e Integridad de BIND9.
  - **PRB-08:** Protección Anti-Ransomware en SMBv3 (Veto de Ejecutables `.exe`).
  - **PRB-09:** Segregación Cruzada RGPD en SGBD (Fisio sin facturas; Administración sin historiales).
  - **PRB-10:** Integridad Transaccional 3FN: Trigger de Facturas con Recálculo Automático.
  - **PRB-11:** Verificación de Repositorio 3-2-1 Cifrado AES-256 con Réplica Off-site Cloud.

---

## 7. Catálogo de Servicios Web Expuestos en Localhost

| Servicio | URL Localhost | Puerto | Contenedor | Propósito y Credenciales |
| :--- | :--- | :--- | :--- | :--- |
| **Portal Intranet Corporativo** | `http://localhost:8082` | `8082/TCP` | `srv-web01-portal` | Dashboard central con estado de los 14 nodos y enlaces directos (también en `http://10.10.1.170`). |
| **Visor de Logs y Auditoría** | `http://localhost:8080` | `8080/TCP` | `srv-mon01-logs` | Monitorización Dozzle en tiempo real de contenedores. |
| **Gestor Visual SGBD (Adminer)** | `http://localhost:8081` | `8081/TCP` | `srv-db-adminer` | Explorador gráfico PostgreSQL (`postgres_admin` / `rehabia_db`). |
| **Panel VPN WireGuard (wg-easy)** | `http://localhost:51821` | `51821/TCP` | `srv-vpn-gw` | Gestión de clientes VPN (Clave: `Rehabia_VPN_2026!`). |

---

## 8. Cuadro Comparativo Global de Modificaciones

| Componente / Archivo | Estado Original | Estado Final Modificado | Impacto Operativo |
| :--- | :--- | :--- | :--- |
| **`docker-compose.yml`** (DNS) | `5353:53` | `5354:53` | Elimina colisión con mDNS del anfitrión. |
| **`docker-compose.yml`** (Volúmenes) | Sin banderas SELinux | Flags `:ro,z` y `:rw,z` | Resuelve denegaciones DAC/MAC en SELinux Enforcing. |
| **`docker-compose.yml`** (OpenLDAP) | `linux/arm64` / `--loglevel stats` | Nativo x86_64 / `--loglevel info` | Evita cierre prematuro por argumento inválido. |
| **`docker-compose.yml`** (WireGuard) | Subred colisionada `10.10.250.0/24` | Red de tránsito `10.10.251.0/24` | Permite acceso web inmediato en `http://localhost:51821`. |
| **`docker-compose.yml`** (Web Portal) | Inexistente | Añadido Nginx en puerto `80` | Proporciona acceso unificado a toda la plataforma. |
| **`docker-compose.yml`** (Adminer) | Inexistente | Añadido Adminer en puerto `8081` | Permite inspección visual del modelo relacional 3FN. |
| **`deploy_rehabia.sh`** | Solo `ip_forward=1` | Desactivación de `bridge-nf-call-iptables` | Garantiza enrutamiento inter-VLAN efectivo en puente. |
| **`nftables.conf`** | Sin NAT | `postrouting { masquerade }` | Asegura simetría de retorno en flujos enrutados. |
| **`smb.conf`** | VFS `full_audit` incompatible | Ajuste a `connect/disconnect` + veto `.exe` | Subsana error de conexión SMB y bloquea malware. |
| **`run_pruebas_tribunal.sh`** | 5 pruebas básicas | 11 pruebas automatizadas | Valida la totalidad de rúbricas académicas del proyecto. |
| **`config/dns/Dockerfile`** | Inexistente (Imagen AMD64 EOL) | Imagen nativa Debian Trixie ARM64 (`rehabia/bind9:9.20-arm64`) | Erradica error `exec format error` en Raspberry Pi ARM64. |
| **`config/dns/named.conf`** | Configuración básica abierta | ACL `rehabia_clients`, recursión segura, DNSSEC auto | Endurecimiento DNS perimetral según buenas prácticas ISC. |
| **`docker-compose.yml`** (LDAP v2) | Volúmenes estáticos `ldap_data` | Volúmenes versionados `ldap_data_v2` + validación `${VAR:?}` | Asegura inicialización limpia del DIT sin pérdida de datos. |
| **`config/dhcp/dhcpd.conf`** | Rangos solapados con clientes | Exclusión de `10.10.1.75` y `10.10.0.15` | Evita colisiones IP entre DHCP y clientes fijos de prueba. |
| **`config/backup/backup_321.sh`** | Dump sin cifrar `latest_rehabia_db.dump` | Solo volcados cifrados AES-256 (`.gpg`) | Garantiza confidencialidad de datos clínicos RGPD en reposo. |
| **`config/backup/restore_drill.sh`** | Destrucción de tabla en producción | Restauración en base de datos temporal `rehabia_drill_db` | Permite simulacros de desastre no destructivos y verificables. |

---

## 9. Corrección Integral de DNS, LDAP y Auditoría de Seguridad (Noviembre 2026)

Con base en la auditoría técnica del despliegue en entorno Raspberry Pi OS (Debian ARM64), se han incorporado las siguientes optimizaciones de arquitectura y seguridad:

### 9.1. Compilación Nativa del Servidor DNS para Arquitectura ARM64
- **Archivo Creado:** [`config/dns/Dockerfile`](/rehabia-docker/config/dns/Dockerfile).
- **Archivos Modificados:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml) (Servicio `srv-dc01-dns`).
- **Problema Detectado:** La imagen oficial de ISC `internetsystemsconsortium/bind9:9.18` fue distribuida exclusivamente para arquitectura AMD64, provocando un fallo de ejecución (`exec format error`) al desplegarse en hosts ARM64 (Raspberry Pi). Asimismo, la rama 9.18 se encuentra en ciclo de fin de vida (EOL).
- **Solución Implementada:** Se diseñó un contenedor personalizado basado en `debian:trixie-slim` que instala de manera nativa los paquetes oficiales de BIND9 para ARM64 (`rehabia/bind9:9.20-arm64`), integrando sondeo de estado (*healthcheck*) periódico mediante `dig`.

### 9.2. Endurecimiento de Políticas de Consulta y Zonas BIND9
- **Archivo Modificado:** [`config/dns/named.conf`](/rehabia-docker/config/dns/named.conf), [`config/dns/zones/db.rehabia.internal`](/rehabia-docker/config/dns/zones/db.rehabia.internal) y [`config/dns/zones/db.10.10`](/rehabia-docker/config/dns/zones/db.10.10).
- **Modificaciones:**
  1. Definición de lista de control de acceso (`acl rehabia_clients { 10.10.0.0/16; 127.0.0.1; };`).
  2. Restricción estricta de consultas, recursión y caché exclusivamente para la red corporativa.
  3. Deshabilitación de transferencias de zona no autorizadas (`allow-transfer { none; };`).
  4. Habilitación de validación DNSSEC automática (`dnssec-validation auto;`).
  5. Actualización del número de serie SOA a `2026110301` en ambas zonas autoritativas.

### 9.3. Despliegue de Volúmenes Versionados y Validación Estricta en OpenLDAP
- **Archivo Modificado:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml) (Servicio `srv-dc01-ldap` y sección `volumes`).
- **Problema Detectado:** Cuando Compose arrancaba sin cargar el `.env` explícito, el contenedor de OpenLDAP se creaba con variables de entorno vacías, inicializando un directorio dañado o vacío. Debido a la persistencia en volúmenes, cambiar el `.env` posteriormente no disparaba la reinicialización del DIT.
- **Solución Implementada:**
  1. Se incorporaron aserciones de Compose obligatorias: `${LDAP_ORGANISATION:?Falta LDAP_ORGANISATION en .env}`, `${DOMAIN_NAME:?Falta DOMAIN_NAME en .env}`, etc., las cuales interrumpen de inmediato el despliegue si alguna variable no está definida.
  2. Se configuraron volúmenes independientes `ldap_data_v2` y `ldap_config_v2`, garantizando una inicialización limpia del árbol DIT corporativo sin eliminar los volúmenes anteriores.
  3. Se añadió un *healthcheck* funcional con `ldapsearch` comprobando la disponibilidad de la base `dc=rehabia,dc=internal`.

### 9.4. Validación de Entorno en Tiempo de Ejecución en `deploy_rehabia.sh`
- **Archivo Modificado:** [`deploy_rehabia.sh`](/rehabia-docker/deploy_rehabia.sh).
- **Modificaciones:**
  1. Anclaje de ruta absoluta (`SCRIPT_DIR`) para garantizar que la ejecución siempre opera desde la raíz del proyecto.
  2. Verificación de existencia y legibilidad del fichero `.env`.
  3. Validación de sintaxis e interpolación previa mediante `docker compose --env-file "$ENV_FILE" config --quiet`.
  4. Despliegue con bandera `--build` para asegurar la compilación local de BIND9.

### 9.5. Corrección de Rangos de Asignación en Servidor DHCP
- **Archivo Modificado:** [`config/dhcp/dhcpd.conf`](/rehabia-docker/config/dhcp/dhcpd.conf).
- **Problema Detectado:** El ámbito dinámico de VLAN 60 (`10.10.0.11 - 10.10.0.120`) incluía la IP `10.10.0.15` (asignada estáticamente al cliente clínico). El ámbito de VLAN 50 (`10.10.1.75 - 10.10.1.89`) incluía la IP `10.10.1.75` (asignada al cliente de recepción).
- **Solución Implementada:** Se ajustaron los rangos dinámicos a `10.10.0.16 10.10.0.120` para VLAN 60 y `10.10.1.76 10.10.1.89` para VLAN 50, erradicando conflictos de capa 3.

### 9.6. Blindaje Criptográfico RGPD en Copias de Seguridad y Simulacros
- **Archivos Modificados:** [`config/backup/backup_321.sh`](/rehabia-docker/config/backup/backup_321.sh) y [`config/backup/restore_drill.sh`](/rehabia-docker/config/backup/restore_drill.sh).
- **Modificaciones:**
  1. En `backup_321.sh`: Eliminación de la creación del archivo `latest_rehabia_db.dump` en texto plano. Todos los volcados se persisten exclusivamente con cifrado simétrico AES-256 (`.gpg`).
  2. En `restore_drill.sh`: El simulacro de recuperación ya no elimina tablas en la base de datos de producción (`rehabia_db`). En su lugar, descifra el último respaldo en una base de datos aislada temporal (`rehabia_drill_db`), verifica el recuento de registros clínicos recuperados y destruye la base de datos de prueba tras registrar el tiempo transcurrido (RTO &lt; 4 horas).

### 9.7. Verificación Rigurosa y Determinista de la Batería del Tribunal
- **Archivo Modificado:** [`scripts/run_pruebas_tribunal.sh`](/rehabia-docker/scripts/run_pruebas_tribunal.sh).
- **Modificaciones:** Se reemplazó el uso indiscriminado de terminadores `|| true` y validaciones cosméticas. Cada prueba (`PRB-01` a `PRB-11`) ahora comprueba rigurosamente el código de salida de los comandos, analiza las cadenas de error esperadas (`permission denied`, `NT_STATUS_ACCESS_DENIED`, etc.) y sólo imprime el estado de prueba superada cuando la aserción técnica se cumple formalmente.

### 9.8. Reasignación de Puerto Host para Portal Intranet Nginx (`8082:80`)
- **Archivos Modificados:** [`docker-compose.yml`](/rehabia-docker/docker-compose.yml), [`config/web/html/index.html`](/rehabia-docker/config/web/html/index.html), [`deploy_rehabia.sh`](/rehabia-docker/deploy_rehabia.sh), [`config/dns/zones/db.rehabia.internal`](/rehabia-docker/config/dns/zones/db.rehabia.internal) y [`config/dns/zones/db.10.10`](/rehabia-docker/config/dns/zones/db.10.10).
- **Problema Detectado:** Al publicar `srv-web01-portal` bajo la regla `80:80`, Docker proxy vinculaba el puerto 80 sobre `0.0.0.0` (todas las interfaces del anfitrión). En equipos con redes adicionales (tales como la pasarela `172.23.0.1` del proyecto `talltech_net`), cualquier acceso HTTP entrante por el puerto 80 estándar era interceptado indebidamente por el portal de Rehabia.
- **Solución Implementada:**
  1. Se modificó el mapeo a `8082:80`, liberando por completo el puerto 80 del anfitrión para evitar colisiones entre proyectos.
  2. Se mantuvo la escucha nativa en el puerto 80 dentro del segmento aislado VLAN 20, habilitando el acceso directo mediante la IP dedicada corporativa: `http://10.10.1.170`.
  3. Se declararon los registros DNS directos (`srv-web01.rehabia.internal`, CNAME `intranet.rehabia.internal`) e inversos PTR (`170.1.10.10.in-addr.arpa`) en BIND9.

---

## 9. Actualización 04/11/2026 — Completado de datos y servicios
Resumen: BBDD ampliada a 150 empleados y datos de ejemplo completos; árbol LDAP con 150 cuentas, equipos, servidores y política `ppolicy`; Samba sincroniza sus usuarios desde OpenLDAP; DHCP con ámbitos de las 4 sedes y 12 reservas de impresora; DNS con nuevos registros. Detalle, verificaciones y pendientes en [`ACTUALIZACION_DATOS_Y_SERVICIOS.md`](ACTUALIZACION_DATOS_Y_SERVICIOS.md). Para aplicarlo hay que recrear los volúmenes de LDAP, PostgreSQL y Samba.

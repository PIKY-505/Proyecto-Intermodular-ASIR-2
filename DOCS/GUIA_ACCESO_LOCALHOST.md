# MANUAL TÉCNICO DE ACCESO Y OPERACIÓN DE INTERFACES LOCALHOST
## Infraestructura Contenerizada y Servicios de Red — Clínica Rehabia
### Consultora Tecnológica: NeuTroN &middot; Ciclo Formativo de Grado Superior


---

### 1. Objeto y Alcance del Documento

El presente documento constituye el manual técnico formal para el despliegue, operación, visualización web y control del ciclo de vida de los servicios de la **Clínica Rehabia**, alojados en la ruta consolidada del sistema anfitrión:

[`/DOCS/`](/DOCS/) (con despliegue ejecutable en [`/rehabia-docker/`](/rehabia-docker/)).

Se proporciona la relación pormenorizada de puntos de enlace locales (`localhost`), puertos expuestos, mecanismos de autenticación, credenciales departamentales y las pautas técnicas necesarias para interpretar la información presentada en cada plataforma. Asimismo, se incorporan las instrucciones operativas para el apagado, purga y eliminación completa de contenedores Docker.

---

### 2. Comandos de Gestión y Eliminación de Contenedores

Para administrar el estado de la infraestructura o realizar un reinicio desde cero previo a una presentación técnica ante el tribunal, se disponen los siguientes procedimientos ejecutables desde el terminal del anfitrión:

#### 2.1. Despliegue e Inicio de la Infraestructura
Para iniciar la totalidad de los 14 contenedores y configurar automáticamente las reglas de reenvío de paquetes IPv4 del sistema:
```bash
cd "/rehabia-docker"
./deploy_rehabia.sh
```
*Alternativamente, si los permisos y módulos del host ya están establecidos:*
```bash
cd "/rehabia-docker"
docker compose up -d
```

#### 2.2. Detención y Borrado Estándar de Contenedores y Redes
Detiene y elimina todos los contenedores del proyecto así como las 8 subredes VLSM creadas, preservando los volúmenes de datos persistentes:
```bash
cd "/rehabia-docker"
docker compose down
```

#### 2.3. Eliminación Completa con Purga de Volúmenes (Reinicio Total)
Detiene los contenedores y destruye de forma definitiva todos los contenedores, redes y volúmenes de almacenamiento persistente (`postgres_data`, `ldap_data`, `samba_shares`, `backup_storage`). Al volver a levantar el entorno, se recrearán las bases de datos y configuraciones iniciales limpias:
```bash
cd "/rehabia-docker"
docker compose down -v
```

#### 2.4. Borrado Forzado y Global de Todos los Contenedores del Host
En caso de requerir una limpieza de emergencia de cualquier contenedor huérfano o residual en el motor Docker del sistema:
```bash
# Detención y borrado forzado de todos los contenedores existentes en el sistema
docker rm -f $(docker ps -aq)
```

#### 2.5. Purga Profunda de Redes y Volúmenes Huérfanos
Para liberar almacenamiento y limpiar artefactos en desuso:
```bash
docker volume prune -f
docker network prune -f
```

---

#### 2.6. Comando NUKE para los contenedores
Borrado forzoso de los contenedores en local

```bash
docker rm -f client-vlan50-recepcion client-vlan60-clinica srv-bkp01 srv-fw01-ngfw srv-dc01-dhcp srv-db-adminer srv-db01-sgbd srv-web01-portal srv-dc01-ldap srv-fs01-smb srv-mon01-logs srv-dc01-dns srv-vpn-gw client-vlan99-guest
```

#### 2.7. Comando NUKE para las Redes del Proyecto
Borrado forzoso e individual de las 8 subredes VLSM creadas por Docker Compose:

```bash
docker network rm rehabia_infra_vlan20_servers rehabia_infra_vlan30_direccion rehabia_infra_vlan40_admin rehabia_infra_vlan50_recepcion rehabia_infra_vlan60_clinica rehabia_infra_vlan70_iot_med rehabia_infra_vlan99_guest rehabia_infra_vpn_roadwarrior
```

#### 2.8. Comando NUKE para los Volúmenes Persistentes del Proyecto
Borrado forzoso e irreversible de los volúmenes de almacenamiento de datos del entorno:

```bash
docker volume rm rehabia_infra_backup_cloud_eu rehabia_infra_backup_raid5_repo rehabia_infra_dhcp_leases rehabia_infra_ldap_config rehabia_infra_ldap_config_v2 rehabia_infra_ldap_data rehabia_infra_ldap_data_v2 rehabia_infra_pg_data rehabia_infra_smb_shares rehabia_infra_vpn_data 2>/dev/null || true
```

#### 2.9. Comando NUKE TOTAL (Contenedores, Redes y Volúmenes en 1 Línea)
Instrucción combinada de purga absoluta para erradicar completamente el despliegue del sistema anfitrión sin afectar a otros contenedores externos:

```bash
docker rm -f client-vlan50-recepcion client-vlan60-clinica srv-bkp01 srv-fw01-ngfw srv-dc01-dhcp srv-db-adminer srv-db01-sgbd srv-web01-portal srv-dc01-ldap srv-fs01-smb srv-mon01-logs srv-dc01-dns srv-vpn-gw client-vlan99-guest 2>/dev/null; docker network rm rehabia_infra_vlan20_servers rehabia_infra_vlan30_direccion rehabia_infra_vlan40_admin rehabia_infra_vlan50_recepcion rehabia_infra_vlan60_clinica rehabia_infra_vlan70_iot_med rehabia_infra_vlan99_guest rehabia_infra_vpn_roadwarrior 2>/dev/null; docker volume rm rehabia_infra_backup_cloud_eu rehabia_infra_backup_raid5_repo rehabia_infra_dhcp_leases rehabia_infra_ldap_config rehabia_infra_ldap_config_v2 rehabia_infra_ldap_data rehabia_infra_ldap_data_v2 rehabia_infra_pg_data rehabia_infra_smb_shares rehabia_infra_vpn_data 2>/dev/null || true
```

### 3. Matriz Resumen de Consolas Web Locales

A continuación se detalla la matriz de consolas accesibles mediante navegador web en la estación de trabajo local:

| Plataforma Web                         | URL de Acceso Local                                                                       | Puerto Host                            | Mecanismo de Autenticación       | Credenciales Requeridas                        |
| :------------------------------------- | :---------------------------------------------------------------------------------------- | :------------------------------------- | :------------------------------- | :--------------------------------------------- |
| **Portal Central Intranet**            | [http://localhost:8082](http://localhost:8082) ó [http://10.10.1.170](http://10.10.1.170) | `8082/TCP` (Host) / `80/TCP` (VLAN 20) | Acceso Abierto Corporativo       | Sin autenticación                              |
| **Visor de Logs en Vivo (Dozzle)**     | [http://localhost:8080](http://localhost:8080)                                            | `8080/TCP`                             | Comunicación Unix Socket         | Sin autenticación                              |
| **Gestor Visual SGBD (Adminer)**       | [http://localhost:8081](http://localhost:8081)                                            | `8081/TCP`                             | Autenticación PostgreSQL / RBAC  | *Véase tabla de roles en § 3.1 y § 4.3*        |
| **Panel VPN WireGuard (wg-easy)**      | [http://localhost:51821](http://localhost:51821)                                          | `51821/TCP`                            | Criptografía Web Bcrypt          | **Contraseña:** `Rehabia_VPN_2026!`            |
| **Servidor de Ficheros SMBv3 (Samba)** | `smb://localhost` ó `\\10.10.1.166`                                                       | `445/TCP`                              | Autenticación SMBv3 / RBAC POSIX | *Véase tabla de credenciales en § 3.1 y § 4.5* |

---

### 3.1. Cuadro Maestro Unificado de Credenciales para Pruebas del Tribunal

Para facilitar la ejecución de pruebas cruzadas por parte del equipo técnico y la verificación por parte del tribunal docente, a continuación se recopilan **todas las credenciales operativas** agrupadas por servicio:

| Entorno / Servicio                | Identificador / Cuenta            | Contraseña / Clave                   | Función / Privilegios en las Pruebas                                                                                 |
| :-------------------------------- | :-------------------------------- | :----------------------------------- | :------------------------------------------------------------------------------------------------------------------- |
| **Host Físico (Raspberry Pi OS)** | `rehabia`                         | `Rehabia_Admin_2026!`                | Acceso SSH / Consola con permisos `sudo` completos sin contraseña.                                                   |
| **Host Físico (Raspberry Pi OS)** | `pi`                              | `Rehabia_Admin_2026!`                | Usuario alternativo SSH / Consola con permisos `sudo`.                                                               |
| **Host Físico (Raspberry Pi OS)** | `root`                            | `Rehabia_Admin_2026!`                | Superusuario administrador de la placa.                                                                              |
| **SGBD PostgreSQL (Adminer)**     | `postgres_admin`                  | `Rehabia_DB_Master_2026!`            | Administrador DBA: acceso a las 16 tablas 3FN, triggers y funciones.                                                 |
| **SGBD PostgreSQL (Adminer)**     | `postgres`                        | `Rehabia_DB_Master_2026!`            | Superusuario del motor de base de datos.                                                                             |
| **SGBD PostgreSQL (Adminer)**     | `usr_clinico`                     | `Clinico_Sec_2026!`                  | Fisioterapia: lee y edita historiales clínicos. **Denegado en facturas.**                                            |
| **SGBD PostgreSQL (Adminer)**     | `usr_recepcion`                   | `Recepcion_Sec_2026!`                | Recepción: altas de pacientes y citas. **Denegado en historiales médicos.**                                          |
| **SGBD PostgreSQL (Adminer)**     | `usr_administracion`              | `Admin_Sec_2026!`                    | Administración: facturas, líneas y pagos. **Denegado en historiales.**                                               |
| **SGBD PostgreSQL (Respaldo)**    | `usr_backup`                      | `Backup_Local_2026!`                 | Usuario de solo lectura para volcados transaccionales de `pg_dump`.                                                  |
| **Directorio OpenLDAP (DIT)**     | `cn=admin,dc=rehabia,dc=internal` | `Rehabia_Admin_2026!`                | Administrador raíz del árbol LDAP (creación de OUs, usuarios y grupos).                                              |
| **Directorio OpenLDAP (Config)**  | `cn=admin,cn=config`              | `Rehabia_Config_2026!`               | Administrador interno de esquemas y módulos dinámicos (`ppolicy`).                                                   |
| **Directorio OpenLDAP (Usuario)** | `lmartin`                         | `Password_Dir_2026!`                 | Dirección General (Grupo `gg_direccion` &middot; GID 5001).                                                          |
| **Directorio OpenLDAP (Usuario)** | `jortiz_adm`                      | `Password_Adm_2026!`                 | Administración y Finanzas (Grupo `gg_administracion` &middot; GID 5002).                                             |
| **Directorio OpenLDAP (Usuario)** | `mruiz_rec`                       | `Password_Rec_2026!`                 | Recepción y Citas (Grupo `gg_recepcion` &middot; GID 5003).                                                          |
| **Directorio OpenLDAP (Usuario)** | `agarcia_fisio`                   | `Password_Clin_2026!`                | Fisioterapia (Grupo `gg_fisios` &middot; GID 5004).                                                                  |
| **Directorio OpenLDAP (Usuario)** | `adm_neutron`                     | `Adm_Strong_Password_2026!`          | Cuenta técnica nominal de soporte y consultoría IT (GID 5099).                                                       |
| **Servidor Samba SMBv3**          | `lmartin`                         | `Password_Dir_2026!`                 | Lectura/Escritura en `\Direccion` y `\Comun_Plantillas`; lectura en el resto.                                        |
| **Servidor Samba SMBv3**          | `jortiz_adm`                      | `Password_Adm_2026!`                 | Lectura/Escritura en `\Administracion`. **Denegado en `\Direccion` y `\Documentacion_Clinica`.**                     |
| **Servidor Samba SMBv3**          | `mruiz_rec`                       | `Password_Rec_2026!`                 | Lectura/Escritura en `\Recepcion_Citas`. **Denegado en `\Direccion`, `\Administracion` y `\Documentacion_Clinica`.** |
| **Servidor Samba SMBv3**          | `agarcia_fisio`                   | `Password_Clin_2026!`                | Lectura/Escritura en `\Documentacion_Clinica`. **Denegado en `\Direccion` y `\Administracion`.**                     |
| **Panel VPN WireGuard (Web)**     | *Sin usuario*                     | `Rehabia_VPN_2026!`                  | Contraseña del panel web de administración en puerto `51821`.                                                        |
| **Cifrado Backups 3-2-1 (GPG)**   | `BACKUP_ENCRYPTION_KEY`           | `Rehabia_Immutable_AES256_Key_2026!` | Clave de cifrado/descifrado simétrico AES-256 para archivos `.gpg`.                                                  |

---

### 4. Guía Detallada y Comprensión de las Interfaces Web

#### 4.1. Portal Central Intranet de la Clínica (`http://localhost:8082` ó `http://10.10.1.170`)
- **Contenedor Responsable:** [`srv-web01-portal`](/rehabia-docker/docker-compose.yml#L278) (Nginx sobre Alpine Linux).
- **URL Host:** [http://localhost:8082](http://localhost:8082).
- **URL IP Dedicada:** [http://10.10.1.170](http://10.10.1.170) (puerto 80 nativo dentro del segmento VLAN 20).
- **Propósito del Mapeo 8082:** Evita la colisión con el puerto 80 del anfitrión y con pasarelas de red virtuales externas (como `talltech_net`).
- **Interpretación de la Interfaz:**
  1. **Encabezado y Estado del Sistema:** Presenta la identidad corporativa y un resumen visual del estado de salud de los 14 contenedores de la infraestructura.
  2. **Panel de Enlaces Rápidos:** Botones de acceso directo a los servicios de gestión técnica (Monitor Dozzle, Gestor Adminer y Servidor WireGuard).
  3. **Mapa de Segmentación VLSM:** Tabla formal con el direccionamiento IP asignado a cada subred (Servidores CPD, Gestión/Dirección, Administración, Recepción, Consultas Médicas, Dispositivos IoT/VoIP, Red de Invitados y Pool VPN).
  4. **Matriz de Pruebas de Tribunal:** Descripción sinóptica de los 11 controles técnicos automatizados para facilitar la explicación ante los evaluadores.

#### 4.2. Visor Centralizado de Auditoría y Trazas en Tiempo Real (`http://localhost:8080`)
- **Contenedor Responsable:** [`srv-mon01-logs`](/rehabia-docker/docker-compose.yml#L223) (Dozzle).
- **URL:** [http://localhost:8080](http://localhost:8080).
- **Interpretación y Navegación:**
  - En el lateral izquierdo figura el árbol con los 14 contenedores en ejecución.
  - Al seleccionar un contenedor, la consola central muestra la salida en tiempo real de eventos del sistema operativo y de los demonios (`stdout` / `stderr`).
- **Casos de Demostración Práctica:**
  - **Auditoría de Cortafuegos:** Seleccionar `srv-fw01-ngfw`. Durante la ejecución de escaneos o tráfico denegado se aprecian las etiquetas `[FW-DROP-GUEST]` y `[FW-DROP-IOT-MED]`.
  - **Auditoría de Base de Datos:** Seleccionar `srv-db01-sgbd`. Se reflejan las conexiones entrantes, consultas procesadas y registros transaccionales.
  - **Auditoría de Archivos SMB:** Seleccionar `srv-fs01-smb`. Refleja los accesos por usuario y las alertas de rechazo de extensiones ejecutables no autorizadas.

#### 4.3. Gestor Visual del Sistema Gestor de Bases de Datos (`http://localhost:8081`)
- **Contenedor Responsable:** [`srv-db-adminer`](/rehabia-docker/docker-compose.yml#L241) (Adminer conectado a PostgreSQL 16).
- **URL:** [http://localhost:8081](http://localhost:8081).
- **Formulario de Conexión:**
  - **Sistema:** Seleccionar `PostgreSQL` en la lista desplegable.
  - **Servidor:** Indicar `srv-db01-sgbd` (resolución interna Docker) o `10.10.1.165`.
  - **Base de datos:** `rehabia_db`.

> [!TIP]
> **Pautas de Validación en Adminer:**
> Al copiar las contraseñas, evite incluir espacios en blanco residuales. En caso de experimentar un error de sesión previa en el navegador, recargue la URL raíz [http://localhost:8081](http://localhost:8081) para reiniciar el formulario de autenticación.

- **Credenciales según el Rol Departamental (Demostración de Principio de Mínimo Privilegio y RGPD):**

| Rol Departamental             | Usuario              | Contraseña                | Capacidades y Restricciones Visibles                                                                                        |
| :---------------------------- | :------------------- | :------------------------ | :-------------------------------------------------------------------------------------------------------------------------- |
| **Administrador de BD (DBA)** | `postgres_admin`     | `Rehabia_DB_Master_2026!` | Acceso irrestricto a las 16 tablas en 3FN, diagramas relacionales, triggers y procedimientos almacenados.                   |
| **Fisioterapeuta / Clínico**  | `usr_clinico`        | `Clinico_Sec_2026!`       | Acceso completo a historiales médicos, evoluciones y citas. **Acceso denegado a tablas de facturación y cobros.**           |
| **Recepción / Admisión**      | `usr_recepcion`      | `Recepcion_Sec_2026!`     | Gestión de pacientes, agendas de citas y bonos. **Acceso denegado a historiales médicos y diagnósticos (RGPD).**            |
| **Administración y Finanzas** | `usr_administracion` | `Admin_Sec_2026!`         | Control de facturas, líneas de detalle, cobros y tratamientos. **Acceso denegado a historiales médicos y fichas clínicas.** |
| **Superusuario Motor SGBD**   | `postgres`           | `Rehabia_DB_Master_2026!` | Mantenimiento interno del cluster PostgreSQL.                                                                               |

#### 4.4. Panel de Concentrador VPN WireGuard (`http://localhost:51821`)
- **Contenedor Responsable:** [`srv-vpn-gw`](/rehabia-docker/docker-compose.yml#L190) (`wg-easy` sobre Linux Kernel WireGuard).
- **URL:** [http://localhost:51821](http://localhost:51821).
- **Autenticación:**
  - **Contraseña:** `Rehabia_VPN_2026!`
- **Interpretación y Funcionalidades:**
  1. **Clientes Pre-configurados en el Concentrador:** Se han inicializado los cuatro perfiles oficiales del escenario corporativo:
     - `Direccion-LMartin` (IPv4 `10.10.250.2` &middot; Dirección General).
     - `Fisioterapia-AGarcia` (IPv4 `10.10.250.3` &middot; Fisioterapeuta Itinerante).
     - `Administracion-JOrtiz` (IPv4 `10.10.250.4` &middot; Administración y Facturación).
     - `Soporte-IT-NeuTroN` (IPv4 `10.10.250.5` &middot; Consultoría Técnica IT).
  2. **Descarga de Configuraciones y Código QR:** Cada cliente dispone de su botón de descarga de archivo `.conf` y de un visor modal con código QR para enrolamiento inmediato en terminales móviles o portátiles corporativos.
  3. **Alta Dinámica de Clientes:** El botón **"+ Nuevo cliente"** permite provisionar perfiles adicionales en tiempo real con asignación dinámica de claves asimétricas Curve25519.
  4. **Control Inmediato de Acceso:** Posibilidad de pausar o revocar túneles de forma instantánea mediante un interruptor sin reiniciar el servicio.

#### 4.5. Servidor de Archivos Compartidos SMBv3 (Samba `SRV-FS01`)
- **Contenedor Responsable:** [`srv-fs01-smb`](/rehabia-docker/docker-compose.yml#L140) (Samba sobre Alpine Linux).
- **Ruta de Conexión:**
  - En Linux (smbclient / gestor de archivos): `smb://localhost/` o `smb://10.10.1.166/`
  - En Windows (Explorador UNC): `\\localhost\` o `\\10.10.1.166\`
- **Puerto Host:** `445/TCP`.
- **Credenciales por Departamento (Mínimo Privilegio y RGPD):**

| Departamento / Rol             | Usuario SMB     | Contraseña            | Grupo POSIX         | Carpetas con Acceso                                                                                                              | Restricciones de Acceso (ABE y RGPD)                                                                  |
| :----------------------------- | :-------------- | :-------------------- | :------------------ | :------------------------------------------------------------------------------------------------------------------------------- | :---------------------------------------------------------------------------------------------------- |
| **Dirección General**          | `lmartin`       | `Password_Dir_2026!`  | `gg_direccion`      | `\Direccion` (RW)<br>`\Administracion` (R)<br>`\Recepcion_Citas` (R)<br>`\Documentacion_Clinica` (R)<br>`\Comun_Plantillas` (RW) | Acceso de supervisión general. Edición exclusiva en carpetas de gerencia y plantillas corporativas.   |
| **Administración y Finanzas**  | `jortiz_adm`    | `Password_Adm_2026!`  | `gg_administracion` | `\Administracion` (RW)<br>`\Recepcion_Citas` (R)<br>`\Comun_Plantillas` (R)                                                      | **Acceso denegado a `\Direccion` y `\Documentacion_Clinica`.** ABE oculta los recursos no permitidos. |
| **Recepción y Admisión**       | `mruiz_rec`     | `Password_Rec_2026!`  | `gg_recepcion`      | `\Recepcion_Citas` (RW)<br>`\Comun_Plantillas` (R)                                                                               | **Acceso denegado a `\Direccion`, `\Administracion` y `\Documentacion_Clinica` (RGPD).**              |
| **Fisioterapeutas / Clínicos** | `agarcia_fisio` | `Password_Clin_2026!` | `gg_fisios`         | `\Documentacion_Clinica` (RW)<br>`\Recepcion_Citas` (R)<br>`\Comun_Plantillas` (R)                                               | **Acceso denegado a `\Direccion` y `\Administracion` (Finanzas).**                                    |

- **Instrucciones de Prueba por Terminal con `smbclient`:**
  ```bash
  # 1. Acceso clínico legítimo a Documentación Médica:
  smbclient //127.0.0.1/Documentacion_Clinica -U agarcia_fisio%Password_Clin_2026! -c 'ls'

  # 2. Acceso administrativo legítimo a Facturas y Gestión:
  smbclient //127.0.0.1/Administracion -U jortiz_adm%Password_Adm_2026! -c 'ls'

  # 3. Prueba de denegación por mínimo privilegio (Recepción intentando acceder a Dirección):
  smbclient //127.0.0.1/Direccion -U mruiz_rec%Password_Rec_2026! -c 'ls'
  # Salida esperada: tree connect failed: NT_STATUS_ACCESS_DENIED
  ```

---

### 5. Servicios de Soporte No HTTP (Parámetros y Puertos)

Los siguientes servicios esenciales no operan bajo protocolo web pero se encuentran expuestos para consumo de la red y pruebas de auditoría:

#### 5.1. Servidor de Nombres Autoritativo BIND9 (Puerto 5354)
- **Contenedor:** [`srv-dc01-dns`](/rehabia-docker/docker-compose.yml#L43).
- **Puertos Host:** `5354:53/udp` y `5354:53/tcp`.
- **IP Interna:** `10.10.1.162`.
- **Comprobación:**
  ```bash
  # Resolución directa
  dig @localhost -p 5354 srv-db01.rehabia.internal +short
  # Resolución inversa
  dig @localhost -p 5354 -x 10.10.1.165 +short
  ```

#### 5.2. Directorio Corporativo OpenLDAP (Puertos 389 y 636)
- **Contenedor:** [`srv-dc01-ldap`](/rehabia-docker/docker-compose.yml#L85).
- **Puertos Host:** `389:389/tcp` (LDAP) y `636:636/tcp` (LDAPS).
- **Base DN:** `dc=rehabia,dc=internal`.
- **Credenciales Administrativas:**
  - **Bind DN:** `cn=admin,dc=rehabia,dc=internal`
  - **Contraseña:** `Rehabia_Admin_2026!`
- **Comprobación de Grupos Departamentales:**
  ```bash
  ldapsearch -x -H ldap://localhost:389 -b "dc=rehabia,dc=internal" "(objectClass=posixGroup)" cn gidNumber memberUid
  ```

#### 5.3. Servidor de Almacenamiento Departamental SMBv3 (Puerto 445)
- **Contenedor:** [`srv-fs01-smb`](/rehabia-docker/docker-compose.yml#L142).
- **Puerto Host:** `445:445/tcp`.
- **Configuración de Seguridad:** Cifrado SMBv3 obligatorio, ABE (Access-Based Enumeration) y filtro anti-ejecutables.
- **Recursos Disponibles:** `\\localhost\Direccion`, `\\localhost\Administracion`, `\\localhost\Recepcion_Citas`, `\\localhost\Documentacion_Clinica`, `\\localhost\Comun_Plantillas`.

#### 5.4. Motor de Base de Datos PostgreSQL 16 (Puerto 5432)
- **Contenedor:** [`srv-db01-sgbd`](/rehabia-docker/docker-compose.yml#L113).
- **Puerto Host:** `5432:5432/tcp`.
- **Conexión Directa por Terminal:**
  ```bash
  psql -h localhost -p 5432 -U postgres_admin -d rehabia_db
  # Contraseña: Rehabia_DB_Master_2026!
  ```

---

### 6. Ejecución de la Batería Automatizada de Pruebas (Tribunal)

Para demostrar en vivo la conformidad del proyecto frente a las rúbricas de evaluación técnica, se ejecuta el script compilado:

```bash
cd "/rehabia-docker"
./scripts/run_pruebas_tribunal.sh
```

El script ejecuta de manera ininterrumpida y reporta los resultados de las 11 pruebas:
1. **PRB-01:** Bloqueo de escaneo Nmap desde VLAN 99 Invitados hacia VLAN 20 Servidores en el cortafuegos.
2. **PRB-02:** Resolución DNS autoritativa de registros de CPD e interrogación de grupos RBAC en OpenLDAP.
3. **PRB-03:** Principio de mínimo privilegio SMBv3 denegando acceso de recepción a la carpeta de Dirección.
4. **PRB-04:** Segregación de roles RGPD en PostgreSQL y rechazo de solapamiento de agenda de fisioterapeutas.
5. **PRB-05:** Simulacro de contingencia y recuperación ante desastres (DRP) en 2 segundos (&lt; 4 horas RTO).
6. **PRB-06:** Aislamiento de dispositivos IoT médicos y terminales VoIP en VLAN 70.
7. **PRB-07:** Resolución inversa DNS mediante zona PTR `db.10.10` y verificación sintáctica de BIND9.
8. **PRB-08:** Bloqueo perimetral y rechazo de malware ejecutable (`.exe`) por el filtro veto de Samba.
9. **PRB-09:** Verificación cruzada RGPD: usuario clínico sin acceso a facturación y administración sin acceso a historiales.
10. **PRB-10:** Integridad transaccional 3FN: recálculo dinámico automático de factura por trigger de base de datos.
11. **PRB-11:** Verificación de copias de seguridad inmutables con cifrado AES-256 y réplica off-site en Cloud UE.


# Proyecto Intermodular: Infraestructura Integral Clínica Rehabia

> **Consultora Tecnológica:** NeuTroN  
> **Participantes:** Germán Diez, Álvaro González y Adrián Piqueras  
> **Docente Evaluador:** Macarena Llamas  
> **Módulos Implicados:** Redes, Seguridad y Alta Disponibilidad (SAD), Administración de Sistemas Operativos (ASO) y Administración de Sistemas Gestores de Bases de Datos (ASGBD)  
> **Ciclo:** Administración de Sistemas Informáticos en Red (ASIR) - 2º Curso / 1º Trimestre  

---

### 1. Resumen Ejecutivo y Contexto de Negocio

El presente proyecto recoge la auditoría, rediseño integral, aseguramiento y despliegue automatizado de la infraestructura de telecomunicaciones, sistemas de información y bases de datos para **Clínica Rehabia**. La entidad opera una red sanitaria especializada en fisioterapia y rehabilitación distribuida en cuatro clínicas físicas ubicadas en la provincia de Bizkaia:

* **Sede Central (Bilbao):** 75 usuarios y Centro de Procesamiento de Datos (CPD) corporativo.
* **Sedes Periféricas:** Barakaldo (30 usuarios), Getxo (25 usuarios) y Durango (20 usuarios).
* **Plantilla Global:** 150 trabajadores (105 fisioterapeutas, 20 recepcionistas, 15 administrativos, 7 directivos, 3 técnicos de soporte).

La intervención transforma una infraestructura heredada vulnerable, plana y carente de controles de acceso en una arquitectura corporativa redundada, de alta disponibilidad, segmentada mediante VLANs y conforme a los estándares de protección de datos médicos definidos en el Reglamento General de Protección de Datos (RGPD, Art. 9 y 32) y la LOPDGDD 3/2018.

---

### 2. Objetivos del Proyecto

#### 2.1. Objetivos Estratégicos de Negocio
* **Escalabilidad y Expansión:** Habilitar un modelo de arquitectura replicable capaz de incorporar nuevas sedes (reserva preconfigurada para una 5ª clínica) sin reestructuración del direccionamiento o los servicios centrales.
* **Cumplimiento RGPD en Datos Médicos:** Garantizar la confidencialidad absoluta de diagnósticos e historiales clínicos mediante el principio de mínimo privilegio.
* **Movilidad Segura y Teletrabajo:** Facilitar el acceso remoto cifrado para el personal itinerante mediante túneles VPN WireGuard auditados.
* **Continuidad de Negocio:** Establecer un protocolo de contingencia que asegure un Tiempo de Recuperación Objetivo (RTO) inferior a 4 horas y un Punto de Recuperación Objetivo (RPO) inferior a 1 hora ante siniestros o incidentes de ransomware.

#### 2.2. Objetivos Técnicos de Arquitectura
* **Segmentación Perimetral por VLAN (8 Subredes):** Separación lógica de tráfico de servidores, dirección, administración, recepción, atención clínica, dispositivos biomédicos (IoT) e invitados.
* **Centralización de Identidades (IAM / OpenLDAP):** Supresión de cuentas genéricas; implementación de un árbol DIT corporativo con directivas estrictas de contraseñas (`ppolicy`) y control de acceso basado en roles (RBAC).
* **SGBD Relacional Normalizado en 3FN:** Diseño e implementación de la base de datos `rehabia_db` en PostgreSQL 16 con segregación granular de tablas entre personal clínico y administrativo, restricciones de integridad referencial y disparadores transaccionales.
* **Almacenamiento Corporativo SMBv3 Seguro:** Servidor de archivos Samba con enumeración basada en acceso (ABE), cuotas de disco y protección anti-ransomware (`veto files`).
* **Respaldo Inmutable 3-2-1 Cifrado:** Copias de seguridad automatizadas con cifrado GPG AES-256, inmutabilidad WORM a nivel de sistema de archivos y réplica externa off-site.

---

### 3. Arquitectura Técnica de la Infraestructura

```
                                  [ INTERNET / WAN ]
                                          |
                        +-----------------+-----------------+
                        |  SRV-FW01: NGFW (nftables/NAT)    |
                        +-----------------+-----------------+
                                          |
     +------------------------------------+------------------------------------+
     |                 |                  |                 |                  |
[VLAN 20: CPD]   [VLAN 30: Dir]    [VLAN 40: Adm]   [VLAN 50: Recep]   [VLAN 60: Clín]
10.10.1.160/28   10.10.1.128/28    10.10.1.96/27     10.10.1.64/27      10.10.0.0/25
  - SRV-DC01       - Dirección       - Facturación     - Recepción        - Fisioterapia
  - SRV-DB01       - Gerencia        - RRHH            - Admisión         - Historias
  - SRV-FS01                                                              
  - SRV-BKP01    [VLAN 70: IoT]    [VLAN 99: Guest]  [VPN ROADWARRIOR]  [VLAN 10: MGMT]
  - SRV-VPN-GW   10.10.1.0/26      10.10.0.128/25    10.10.250.0/26     10.10.1.144/28
  - SRV-MON01      - Ecógrafos       - Clientes        - WireGuard        - Gestión IT
  - SRV-WEB01      - VoIP            - Aislamiento       MFA Clientes       Switches/AP
```
<p align="center">Figura 1: Topología lógica de red corporativa y segmentación departamental.</p>

#### 3.1. Plan de Direccionamiento IP (VLSM / CIDR)
Cada sede dispone de un bloque privado `/16` (Bilbao: `10.10.0.0/16`, Barakaldo: `10.20.0.0/16`, Getxo: `10.30.0.0/16`, Durango: `10.40.0.0/16`). La distribución VLSM para la sede central y servicios comunes comprende:

| VLAN | Segmento / Función | Subred / CIDR | Máscara | Pasarela (GW) | Rango de Hosts | Asignación |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **VLAN 60** | Atención Clínica | `10.10.0.0/25` | `255.255.255.128` | `10.10.0.1` | `10.10.0.2 - 10.10.0.126` | DHCP |
| **VLAN 99** | Clientes e Invitados (Wi-Fi) | `10.10.0.128/25` | `255.255.255.128` | `10.10.0.129` | `10.10.0.130 - 10.10.0.254` | DHCP (Lease 2h) |
| **VLAN 70** | Electromedicina e IoT / VoIP | `10.10.1.0/26` | `255.255.255.192` | `10.10.1.1` | `10.10.1.2 - 10.10.1.62` | Reserva DHCP |
| **VLAN 50** | Recepción e Impresión | `10.10.1.64/27` | `255.255.255.224` | `10.10.1.65` | `10.10.1.66 - 10.10.1.94` | DHCP + MAC |
| **VLAN 40** | Administración y Finanzas | `10.10.1.96/27` | `255.255.255.224` | `10.10.1.97` | `10.10.1.98 - 10.10.1.126` | DHCP |
| **VLAN 30** | Dirección General | `10.10.1.128/28` | `255.255.255.240` | `10.10.1.129` | `10.10.1.130 - 10.10.1.142` | DHCP |
| **VLAN 10** | Gestión de Red (MGMT) | `10.10.1.144/28` | `255.255.255.240` | `10.10.1.145` | `10.10.1.146 - 10.10.1.158` | IP Estática |
| **VLAN 20** | Servidores de Producción (CPD) | `10.10.1.160/28` | `255.255.255.240` | `10.10.1.161` | `10.10.1.162 - 10.10.1.174` | IP Estática |
| **VPN-RW** | Teletrabajo Remoto WireGuard | `10.10.250.0/26` | `255.255.255.192` | `10.10.250.1` | `10.10.250.2 - 10.10.250.62` | Configuración VPN |

<p align="center">Figura 2: Esquema de direccionamiento de subredes VLSM de la sede central.</p>

#### 3.2. Catálogo de Servidores y Servicios del CPD (VLAN 20)
* **`srv-fw01-ngfw` (10.10.1.161 / Gateways):** Cortafuegos perimetral basado en Linux `nftables`, con enrutamiento entre VLANs, políticas de aislamiento para invitados e IoT, y traslación de direcciones de red (SNAT/Masquerade).
* **`srv-dc01-dns` (10.10.1.162):** Servidor DNS autoritativo BIND9 con soporte nativo ARM64/x86_64, zonas directas (`rehabia.internal`) y zonas inversas PTR (`10.10.in-addr.arpa`).
* **`srv-dc01-dhcp` (10.10.1.163):** Servidor DHCP Kea con pools diferenciados y asignación dinámica por interfaz de red.
* **`srv-dc01-ldap` (10.10.1.164):** Directorio corporativo OpenLDAP con árbol DIT estructurado (`ou=Usuarios`, `ou=Grupos_RBAC`, `ou=Equipos`), clases `posixAccount`/`posixGroup` y módulo de seguridad `ppolicy`.
* **`srv-db01-sgbd` (10.10.1.165):** Motor relacional PostgreSQL 16 con base de datos `rehabia_fisioterapia`, 16 tablas en 3FN, disparadores automáticos de facturación y roles RBAC RGPD.
* **`srv-fs01-smb` (10.10.1.166):** Servidor de archivos Samba SMBv3 con directivas de mínimo privilegio (`Direccion`, `Administracion`, `Recepcion_Citas`, `Clinica_Fisioterapia`, `Publico`) y filtrado estricto anti-ejecutables.
* **`srv-bkp01` (10.10.1.167):** Sistema de copias de seguridad automatizado bajo norma 3-2-1 con cifrado simétrico GPG AES-256, inmutabilidad WORM (`chattr +i`) y réplica Cloud UE.
* **`srv-vpn-gw` (10.10.1.168 / 10.10.250.1):** Servidor VPN WireGuard con consola de administración web para gestión de perfiles roadwarrior corporativos.
* **`srv-mon01-logs` (10.10.1.169):** Plataforma Dozzle para la visualización centralizada de registros y trazas en tiempo real.
* **`srv-web01-portal` (10.10.1.170):** Portal web corporativo Nginx de bienvenida e intranet con enlaces directos a los servicios clínicos y paneles de control.
* **`srv-db-adminer` (10.10.1.171):** Interfaz gráfica web Adminer para administración de bases de datos.

---

### 4. Modelo de Datos y Seguridad en el SGBD (PostgreSQL 16)

La base de datos relacional `rehabia_fisioterapia` erradica el registro duplicado de información mediante una estructuración exhaustiva en Tercera Forma Normal (3FN), organizada en 6 módulos funcionales:
1. **Estructura Corporativa y Personal:** `sedes`, `salas`, `empleados`.
2. **Gestión de Pacientes:** `pacientes`, `mutuas_aseguradoras`, `consentimientos_rgpd`.
3. **Agenda y Citas Médicas:** `citas`, `estados_cita`. Se impone la restricción compuesta `UNIQUE(id_fisioterapeuta, fecha_hora)` y `UNIQUE(id_sala, fecha_hora)` para impedir colisiones o dobles reservas de especialistas.
4. **Historial Clínico y Fisioterapia (Datos Sensibles):** `evaluaciones_clinicas`, `planes_tratamiento`, `sesiones_evolucion`, `pautas_ejercicios`.
5. **Catálogo de Servicios:** `tratamientos`, `bonos_sesiones`.
6. **Facturación y Finanzas:** `facturas`, `lineas_factura`, `pagos`. Dispone de un disparador transaccional (`trigger_recalcular_factura`) que recalcula el importe total ante la inserción, edición o borrado de líneas de tratamiento.

#### Control de Accesos por Rol (RGPD Art. 9)
* **`usr_clinico`:** Permisos completos sobre historiales, evaluaciones y evolución del paciente. Acceso denegado a facturas, cobros y nóminas.
* **`usr_recepcion`:** Permisos sobre altas de pacientes, asignación de citas y bonos. Acceso denegado a historiales médicos y facturación contable.
* **`usr_administracion`:** Permisos completos sobre facturación, cobros y tratamientos. Acceso denegado a historiales clínicos y diagnósticos de salud.

---

### 5. Respaldo Inmutable 3-2-1 y Continuidad de Negocio

La política de continuidad de negocio garantiza la recuperación ante incidentes críticos (fallo físico de almacenamiento, siniestro en sede o ataque de cifrado malicioso):
* **3 Copias:** Datos activos de producción, repositorio local en `SRV-BKP01` y réplica off-site externa.
* **2 Soportes Distintos:** Almacenamiento primario en volumen PostgreSQL y repositorio independiente en sistema de archivos de backup.
* **1 Copia Externa (Off-site):** Replicación programada a volumen simulado Cloud en región europea.
* **Cifrado Fuerte:** Todos los volcados se procesan mediante GNU Privacy Guard (GPG) con algoritmo AES-256.
* **Inmutabilidad WORM:** Los ficheros generados en el repositorio local son bloqueados mediante atributos del sistema de archivos (`chattr +i`), impidiendo su alteración o borrado accidental o por ransomware.
* **Objetivos Operativos:** RTO < 4 horas (demostrado en simulacro en 2 segundos) y RPO < 1 hora.

---

### 6. Batería de Pruebas y Evidencias para el Tribunal

El proyecto incluye un script de auditoría automatizada ([`scripts/run_pruebas_tribunal.sh`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/rehabia-docker/scripts/run_pruebas_tribunal.sh)) que evalúa en tiempo real 11 puntos de control:

| Código | Prueba Realizada | Resultado | Criterio de Aceptación Verificado |
| :---: | :--- | :---: | :--- |
| **PRB-01** | Aislamiento VLAN 99 (Invitados) -> CPD | **SUPERADA** | Nmap reporta puertos 389, 445 y 5432 filtrados; traza `[FW-DROP-GUEST]` en firewall. |
| **PRB-02** | Resolución DNS y Consulta Árbol LDAP | **SUPERADA** | FQDN `srv-db01.rehabia.internal` resuelto (10.10.1.165) y 4 grupos POSIX RBAC listados. |
| **PRB-03** | Mínimo Privilegio en Ficheros SMBv3 | **SUPERADA** | Recepción (`mruiz_rec`) denegada en recurso `\Direccion` (`NT_STATUS_ACCESS_DENIED`). |
| **PRB-04** | Segregación RGPD e Integridad en SGBD | **SUPERADA** | Recepción denegada en historial clínico; bloqueo de inserción de cita médica solapada. |
| **PRB-05** | Simulacro de Disaster Recovery (< 4h RTO)| **SUPERADA** | Descifrado AES-256 y restauración completa en base de datos de test en 2 segundos. |
| **PRB-06** | Aislamiento Perimetral IoT Médico (VLAN 70)| **SUPERADA** | Descarte estricto de tráfico hacia Internet y gestión desde dispositivos electromédicos. |
| **PRB-07** | Resolución Inversa PTR e Integridad BIND9 | **SUPERADA** | Comprobación de zona inversa `db.10.10` y verificación sintáctica de zonas maestras. |
| **PRB-08** | Protección Anti-Ransomware SMBv3 | **SUPERADA** | Directiva `veto files` impide la subida de ejecutables (`.exe`, `.bat`, `.sh`, `.vbs`). |
| **PRB-09** | Segregación Cruzada RGPD (Médico vs Admin) | **SUPERADA** | Fisioterapeutas denegados en facturación; administración denegada en historial médico. |
| **PRB-10** | Disparador Transaccional de Facturación (3FN)| **SUPERADA** | Recálculo automático de importe de factura tras añadir línea de servicio. |
| **PRB-11** | Repositorio de Respaldo 3-2-1 Inmutable | **SUPERADA** | Existencia de copias cifradas AES-256 en repositorio local inmutable y réplica Cloud UE. |

<p align="center">Figura 3: Resumen de resultados de la suite de validación técnica.</p>

---

### 7. Guía Rápida de Despliegue y Acceso a Servicios

#### 7.1. Requisitos Previos
* Motor Docker Engine 24+ y Docker Compose v2 instalados.
* Arquitectura de procesador compatible: `x86_64` (Linux/Fedora/Debian) o `arm64` (Raspberry Pi 4/5 con Raspberry Pi OS de 64 bits).

#### 7.2. Despliegue Automatizado en 1 Paso
Situarse en la raíz del proyecto y ejecutar el script orquestador:
```bash
cd rehabia-docker
./deploy_rehabia.sh
```
El script compila las imágenes necesarias, valida los entornos, genera la configuración de red y levanta los 14 contenedores de la infraestructura.

#### 7.3. URLs y Puntos de Acceso en Localhost
* **Portal Intranet de Bienvenida:** [http://localhost:8082](http://localhost:8082) o directamente por su IP corporativa [http://10.10.1.170](http://10.10.1.170)
* **Consola de Logs en Vivo (Dozzle / SRV-MON01):** [http://localhost:8080](http://localhost:8080)
* **Administrador Web de Base de Datos (Adminer):** [http://localhost:8081](http://localhost:8081)
* **Panel de Control VPN WireGuard (SRV-VPN-GW):** [http://localhost:51821](http://localhost:51821) *(Contraseña: `Rehabia_VPN_2026!`)*
* **Servidor de Archivos Compartidos SMBv3 (Samba / SRV-FS01):** `smb://localhost` ó `\\10.10.1.166` (Puerto `445/TCP`).
  - *Dirección General:* Usuario `lmartin` &middot; Clave `Password_Dir_2026!`
  - *Administración:* Usuario `jortiz_adm` &middot; Clave `Password_Adm_2026!`
  - *Recepción / Citas:* Usuario `mruiz_rec` &middot; Clave `Password_Rec_2026!`
  - *Fisioterapia / Clínica:* Usuario `agarcia_fisio` &middot; Clave `Password_Clin_2026!`

#### 7.4. Ejecución de la Suite de Evidencias
Para lanzar la auditoría técnica completa ante el tribunal:
```bash
./scripts/run_pruebas_tribunal.sh
```

#### 7.5. Comando de Purga Absoluta (NUKE)
Para desmantelar íntegramente los contenedores, redes VLSM y volúmenes persistentes del sistema local:
```bash
docker rm -f client-vlan50-recepcion client-vlan60-clinica srv-bkp01 srv-fw01-ngfw srv-dc01-dhcp srv-db-adminer srv-db01-sgbd srv-web01-portal srv-dc01-ldap srv-fs01-smb srv-mon01-logs srv-dc01-dns srv-vpn-gw client-vlan99-guest 2>/dev/null; docker network rm rehabia_infra_vlan20_servers rehabia_infra_vlan30_direccion rehabia_infra_vlan40_admin rehabia_infra_vlan50_recepcion rehabia_infra_vlan60_clinica rehabia_infra_vlan70_iot_med rehabia_infra_vlan99_guest rehabia_infra_vpn_roadwarrior 2>/dev/null; docker volume rm rehabia_infra_backup_cloud_eu rehabia_infra_backup_raid5_repo rehabia_infra_dhcp_leases rehabia_infra_ldap_config rehabia_infra_ldap_config_v2 rehabia_infra_ldap_data rehabia_infra_ldap_data_v2 rehabia_infra_pg_data rehabia_infra_smb_shares rehabia_infra_vpn_data 2>/dev/null || true
```

#### 7.6. Reinstalación Automática en la Tarjeta MicroSD
Para purgar y reinstalar desde cero el proyecto en la microSD conectada al equipo anfitrión:
```bash
sudo ./reinstalar_proyecto_microsd.sh
```

---

### 8. Estructura Documental del Repositorio

La documentación completa del proyecto se encuentra centralizada en el directorio [`DOCS/`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/):

* [`DOCS/Intermodular 1º Trimestre 2º Año.docx`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/Intermodular%201º%20Trimestre%202º%20Año.docx): Memoria técnica oficial del proyecto intermodular.
* [`DOCS/GUIA_ACCESO_LOCALHOST.md`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/GUIA_ACCESO_LOCALHOST.md): Manual de operación local y comandos de auditoría.
* [`DOCS/BASE.md`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/BASE.md): Guía explicativa simplificada de la arquitectura en tablas y puntos clave.
* [`DOCS/MANUAL_DESPLIEGUE_USB_RPI.md`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/MANUAL_DESPLIEGUE_USB_RPI.md): Procedimiento de puesta en marcha sobre hardware físico Raspberry Pi.
* [`DOCS/REGISTRO_CAMBIOS_DESPLIEGUE.md`](file:///home/raven/NEST/FP/2º/PI/PI%201/MAKA/DOCS/REGISTRO_CAMBIOS_DESPLIEGUE.md): Trazabilidad de incidencias y correcciones de compatibilidad multiplataforma.


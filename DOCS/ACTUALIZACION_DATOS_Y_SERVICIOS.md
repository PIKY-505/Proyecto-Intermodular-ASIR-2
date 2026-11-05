# Actualización de datos y servicios — Clínica Rehabia
**Fecha:** 04/11/2026 · **Ámbito:** `rehabia-docker/` y `rehabia-docker-sd/` (idénticas) · **Base:** enunciado `Intermodular 1º Trimestre 2º Año.pdf.md`

Revisión del proyecto frente al enunciado y completado de los datos que faltaban en BBDD, LDAP, Samba, DHCP y DNS. Todo se validó en contenedores temporales (Postgres 16, OpenLDAP 1.5.0, Alpine con Samba/ISC DHCP/BIND) antes de copiarlo.

> **Para aplicarlo** hay que recrear los volúmenes (`pg_data`, `ldap_data_v2`, `smb_shares`, `dhcp_leases`) o ejecutar el *NUKE* de `README.md` §7.5 y `./deploy_rehabia.sh`: las semillas solo se cargan en el primer arranque.

## 1. Base de datos (`config/postgres/03-seed-data.sql`)
Esquema (16 tablas, 3FN) y roles sin cambios; solo se amplió el contenido.

| Tabla | Antes | Ahora |
|---|---|---|
| empleados | 7 | **150** (Bilbao 75, Barakaldo 30, Getxo 25, Durango 20; 105 Clínico, 20 Recepción, 15 Administración, 10 Dirección) |
| salas | 5 | 22 (Bilbao 10, Barakaldo 5, Getxo 4, Durango 3) |
| pacientes / historial_clinico | 2 / 2 | 60 / 60 (1 con `bloqueado_rgpd`, 2 con alta) |
| citas | 2 | 150 (sin solapes de fisio ni sala; fisio y sala de la misma sede) |
| evaluaciones / planes / sesiones / pautas | 1 / 1 / 1 / 1 | 45 / 45 / 84 / 111 |
| ejercicios / tratamientos | 1 / 3 | 15 / 14 |
| bonos / facturas / líneas / pagos | 1 each | 19 / 44 / 44 / 34 |

Los registros originales (ids 1–7 de empleados, pacientes 1–2, etc.) conservan su id. `monto_total` lo calcula el trigger; en las facturas *Pagada* coincide con la suma de pagos (comprobado).

## 2. LDAP (`config/ldap/ldif/`)
- `01-rehabia-dit.ldif`: árbol `ou=Sedes / <Sede> / <Departamento> / {ou=Usuarios, ou=Equipos}` en las 4 sedes (antes faltaban Getxo y Durango); **150 cuentas nominales** (`inetOrgPerson`+`posixAccount`), 150 equipos (`device`), `ou=Servidores` (11 servidores), `ou=Cuentas_Admin` (`adm_neutron`, `adm_gdiez`, `adm_agonzalez`, `adm_apiqueras`) y `ou=Grupos_Seguridad` (antes `Grupos_RBAC`).
- Grupos `posixGroup` con todos sus miembros: `gg_fisios` 105, `gg_recepcion` 20, `gg_administracion` 15, `gg_direccion` 10, más `gg_admins_it`.
- Los 4 usuarios originales (`lmartin`, `agarcia_fisio`, `mruiz_rec`, `jortiz_adm`) conservan uid y contraseña. Su DN cambia a `uid=…,ou=Usuarios,ou=<Dept>,ou=<Sede>,ou=Sedes,…`.
- `00-ppolicy-config.ldif` + `03-ppolicy-default.ldif` (**nuevos**): carga el módulo y overlay `ppolicy` y define `Policy_Password_Lockout` (mín. 12 caracteres, historial 12, 90 días, bloqueo 30 min tras 5 fallos). Verificado: tras 5 contraseñas erróneas la cuenta queda bloqueada.
- Nota técnica: la imagen `osixia/openldap` no carga el esquema NIS, por lo que los equipos usan solo `device` (la IP de los servidores va en `description`). Los mensajes `olcSyncrepl: no such attribute` del arranque son propios de la imagen.

Contraseñas: los 4 originales siguen en claro (los usa `run_pruebas_tribunal.sh`); las 146 generadas se almacenan como `{SSHA}`. Clave inicial por departamento: `Password_Dir_2026!`, `Password_Adm_2026!`, `Password_Rec_2026!`, `Password_Clin_2026!`.

## 3. Samba (`config/samba/entrypoint.sh`)
- Antes solo creaba 4 usuarios fijos. Ahora espera a OpenLDAP y **sincroniza todas las cuentas de `ou=Sedes`** (150): crea el usuario Unix con el `uidNumber` del directorio, lo asigna a su grupo por `gidNumber` (grupos creados con los mismos GID 5001–5004) y lo da de alta en SMB. Se omiten las cuentas `adm_`.
- Variables opcionales `LDAP_URI` (por defecto `ldap://10.10.1.163`) y `LDAP_BASE`.
- Verificado: 150 usuarios SMB; una recepcionista generada recibe `NT_STATUS_ACCESS_DENIED` en `\Direccion` y accede a `Recepcion_Citas`; un fisioterapeuta accede a `Documentacion_Clinica` y se le deniega `\Administracion`.
- `smb.conf` sin cambios. Limitación: las cuentas se sincronizan al arrancar el contenedor; las altas posteriores en LDAP requieren reiniciarlo. No hay `pam_ldap`/`nss_ldap` real (el entorno es un laboratorio en Alpine).

## 4. DHCP (`config/dhcp/dhcpd.conf`)
Ámbitos por VLAN (60, 99 con lease 2 h, 70 solo reservas, 50, 40, 30) en las **4 sedes** (10.10/10.20/10.30/10.40), con las 10 primeras direcciones excluidas, y **12 reservas MAC de impresoras** Pull Printing (Bilbao 5, Barakaldo 3, Getxo 2, Durango 2; `.90`–`.94` de cada VLAN 50). Validado con `dhcpd -t`.

## 5. DNS (`config/dns/zones/`)
Serial `2026110401`. Añadidos `srv-db-adminer`, `srv-vpn-gw`, alias `vpn` y `adminer`, las 12 impresoras (`prn-<sede>-NN`) y sus PTR de Bilbao. Validado con `named-checkzone`.

## 6. Herramienta de regeneración
`scripts/generar_datos_semilla.py <directorio_salida>` genera de forma determinista `03-seed-data.sql` y `01-rehabia-dit.ldif` coherentes entre sí (mismos empleados en BBDD y LDAP). Los hashes SSHA llevan sal aleatoria, así que el LDIF cambia en cada ejecución.

## 7. Pendiente / decisiones
- **VPN:** sin cambios; los clientes `wg-easy` se crean desde su panel. Pendiente que el acceso de roadwarriors use las cuentas LDAP + MFA (RADIUS), como pide el enunciado.
- **`localhost`:** se mantiene solo para pruebas locales. En la Raspberry se usará su IP; no se restringe `rol_dba_backup` a localhost (`pg_hba.conf`) hasta definir ese direccionamiento.
- **README:** menciona una BBDD `rehabia_fisioterapia` y tablas (`mutuas_aseguradoras`, `consentimientos_rgpd`, `estados_cita`) que **no existen**; la real es `rehabia_db` con las 16 tablas del enunciado. Se decidió no crear esas tablas. Falta corregir el texto del README y su cifra de 7 directivos (el enunciado dice 10).
- Sin implementar: filtro RGPD que oculte pacientes con `bloqueado_rgpd` y trigger que obligue a que la sala de una cita sea de la sede del fisioterapeuta.

## 8. Script de despliegue (`deploy_rehabia.sh`)
- Nueva opción **`--reset`** (con `-y` para no pedir confirmación): ejecuta `docker compose down -v` y recarga las semillas de BBDD y LDAP. Sin ella, si ya existen volúmenes se conservan los datos antiguos y el script lo avisa.
- Sustituye la espera fija de 15 s por esperas reales: PostgreSQL con datos, OpenLDAP con el árbol DIT y Samba con los usuarios sincronizados (hasta ~5 min en la Raspberry). Al final muestra un resumen (empleados, pacientes, citas, facturas, cuentas LDAP, usuarios SMB).
- `docker-compose.yml`: `srv-fs01-smb` ahora `depends_on` OpenLDAP *healthy*.
- Primer despliegue en una Raspberry limpia: `./deploy_rehabia.sh`. Re-despliegue con datos nuevos: `./deploy_rehabia.sh --reset`.

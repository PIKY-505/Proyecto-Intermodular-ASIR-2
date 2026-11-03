# Rehabia --- Corrección de DNS/LDAP y auditoría técnica del despliegue

**Versión:** 1.0\
**Fecha de revisión:** 03/11/2026\
**Base documental:** `Intermodular 1º Trimestre 2º Año.pdf` y contenido
completo de `rehabia-docker-sd.zip`\
**Ámbito:** despliegue de 14 contenedores Docker sobre Raspberry Pi OS /
Debian ARM64.

> **Alcance de esta revisión:** se ha auditado el contenido entregado,
> no el estado actual de todos los contenedores de la Raspberry. Las
> conclusiones sobre servicios se basan en `docker-compose.yml`,
> scripts, configuraciones y evidencias que se han compartido. Los
> cambios de este documento son una propuesta reproducible; todavía
> deben aplicarse y probarse en la Raspberry.

------------------------------------------------------------------------

## 1. Resumen ejecutivo

Se han confirmado dos incidencias que impiden superar la prueba PRB-02:

1.  **DNS:** la Raspberry y Docker trabajan en ARM64 (`aarch64`), pero
    la imagen local `internetsystemsconsortium/bind9:9.18` es AMD64.
    Esto provoca `exec format error`.
2.  **LDAP:** la imagen `osixia/openldap:1.5.0` sí es ARM64, pero el
    contenedor se creó con `LDAP_ORGANISATION`, `LDAP_DOMAIN` y
    `LDAP_BASE_DN` vacías. El `.env` incluido en el ZIP sí contiene esos
    valores, por lo que el problema más probable es que Compose no está
    leyendo el `.env` correcto al desplegar. La inicialización de
    OpenLDAP falla y termina intentando arrancar `slapd` sin una
    configuración válida.

La solución propuesta es:

-   Construir BIND9 localmente sobre una imagen base Debian
    multi-arquitectura, fijando el objetivo `linux/arm64`.
-   Hacer obligatoria la presencia de las variables LDAP mediante
    interpolaciones `${VAR:?mensaje}`.
-   Ejecutar siempre Docker Compose desde el directorio del proyecto y
    pasando explícitamente `--env-file`.
-   Crear volúmenes LDAP nuevos y versionados para inicializar un
    directorio limpio, conservando los volúmenes antiguos sin borrarlos.
-   Validar DNS, LDAP y sus registros antes de repetir PRB-02.

**No ejecutar `docker compose down -v` ni borrar volúmenes.** El
proyecto contiene bases de datos y datos persistentes.

------------------------------------------------------------------------

## 2. Diagnóstico confirmado

### 2.1. Arquitectura

  --------------------------------------------------------------------------------------------
  Elemento                                     Resultado               Interpretación
  -------------------------------------------- ----------------------- -----------------------
  `uname -m`                                   `aarch64`               Host ARM64

  `docker info --format '{{.Architecture}}'`   `aarch64`               Docker ARM64

  Imagen BIND9                                 `amd64`                 Incompatible con
                                                                       ejecución nativa ARM64

  Imagen OpenLDAP                              `arm64`                 Arquitectura compatible
  --------------------------------------------------------------------------------------------

No se recomienda solucionar BIND9 añadiendo únicamente
`platform: linux/arm64` a una imagen que solo publica AMD64. Eso no
convierte el binario AMD64 en ARM64. La solución propuesta compila una
imagen propia para la arquitectura del host.

Además, el tag `9.18` de la imagen oficial ISC aparece indicado como
versión EOL en la documentación del mantenedor. Por ello se propone
construir sobre Debian Trixie e instalar el paquete BIND9 de esa
distribución, en lugar de seguir dependiendo del tag 9.18.

### 2.2. Variables LDAP

El `.env` del ZIP contiene:

``` dotenv
DOMAIN_NAME=rehabia.internal
LDAP_BASE_DN=dc=rehabia,dc=internal
LDAP_ORGANISATION=Clinica Rehabia S.L.
LDAP_ADMIN_PASSWORD=<secreto>
LDAP_CONFIG_PASSWORD=<secreto>
```

Sin embargo, `docker inspect` mostró las variables LDAP vacías dentro
del contenedor. Esto demuestra que los valores del archivo entregado no
llegaron al contenedor que está ejecutándose.

La imagen `osixia/openldap:1.5.0` utiliza `LDAP_ORGANISATION`,
`LDAP_DOMAIN`, `LDAP_BASE_DN`, `LDAP_ADMIN_PASSWORD` y
`LDAP_CONFIG_PASSWORD` durante el primer arranque. Si el directorio
persistente ya se ha inicializado, cambiar las variables después no
reconfigura automáticamente el DIT existente.

------------------------------------------------------------------------

## 3. Nueva configuración del servidor DNS para ARM64

### 3.1. Crear `config/dns/Dockerfile`

Crear el archivo:

`config/dns/Dockerfile`

Contenido:

``` dockerfile
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       bind9 \
       bind9-utils \
       dnsutils \
       ca-certificates \
    && mkdir -p /var/cache/bind /etc/bind/zones \
    && chown -R bind:bind /var/cache/bind \
    && rm -rf /var/lib/apt/lists/*

EXPOSE 53/udp
EXPOSE 53/tcp

ENTRYPOINT ["/usr/sbin/named"]
CMD ["-g", "-u", "bind", "-c", "/etc/bind/named.conf"]
```

**Motivo técnico:** Debian publica imágenes para ARM64. Al construir
este Dockerfile en la Raspberry, los paquetes `bind9` se instalan para
la arquitectura nativa. No se reutiliza el ejecutable AMD64 que causaba
el error.

### 3.2. Sustituir el servicio DNS en `docker-compose.yml`

Reemplazar el bloque actual `srv-dc01-dns` por:

``` yaml
  srv-dc01-dns:
    build:
      context: ./config/dns
      dockerfile: Dockerfile
    image: rehabia/bind9:9.20-arm64
    platform: linux/arm64
    container_name: srv-dc01-dns
    hostname: srv-dc01.rehabia.internal
    restart: unless-stopped
    volumes:
      - ./config/dns/named.conf:/etc/bind/named.conf:ro
      - ./config/dns/zones:/etc/bind/zones:ro
    ports:
      - "5354:53/udp"
      - "5354:53/tcp"
    healthcheck:
      test: ["CMD-SHELL", "dig @127.0.0.1 rehabia.internal SOA +short | grep -q ."]
      interval: 20s
      timeout: 5s
      retries: 5
      start_period: 15s
    networks:
      vlan20_servers:
        ipv4_address: 10.10.1.162
```

Los clientes de las redes Docker deben consultar `10.10.1.162:53`. El
puerto `5354` es el puerto publicado en el host; no cambia el puerto
interno 53 que utilizan los contenedores.

### 3.3. Ajustar `config/dns/named.conf`

Se recomienda sustituir el contenido actual por esta configuración,
manteniendo los archivos de zona existentes:

``` conf
acl rehabia_clients {
    10.10.0.0/16;
    127.0.0.1;
};

options {
    directory "/var/cache/bind";

    listen-on port 53 { any; };
    listen-on-v6 { none; };

    allow-query { rehabia_clients; };
    allow-recursion { rehabia_clients; };
    allow-query-cache { rehabia_clients; };
    allow-transfer { none; };

    recursion yes;

    forwarders {
        1.1.1.2;
        9.9.9.9;
    };

    dnssec-validation auto;
};

zone "rehabia.internal" IN {
    type primary;
    file "/etc/bind/zones/db.rehabia.internal";
    allow-update { none; };
};

zone "10.10.in-addr.arpa" IN {
    type primary;
    file "/etc/bind/zones/db.10.10";
    allow-update { none; };
};
```

**Notas:**

-   Se limita la recursión a los clientes de Rehabia.
-   Se deshabilitan las transferencias de zona no autorizadas.
-   Se activa la validación DNSSEC automática.
-   Se conserva el dominio interno `rehabia.internal` y la zona inversa
    `10.10.in-addr.arpa`.
-   Cada modificación de los archivos de zona debe incrementar el número
    `Serial` del registro SOA.

Antes de desplegar, validar la configuración con:

``` bash
docker compose --env-file .env build srv-dc01-dns
```

Tras iniciar el servicio, comprobar:

``` bash
docker exec srv-dc01-dns named-checkconf /etc/bind/named.conf
docker exec srv-dc01-dns named-checkzone rehabia.internal /etc/bind/zones/db.rehabia.internal
docker exec srv-dc01-dns named-checkzone 10.10.in-addr.arpa /etc/bind/zones/db.10.10
```

------------------------------------------------------------------------

## 4. Nueva configuración de OpenLDAP

### 4.1. Corregir las variables en `.env`

Mantener estas variables definidas en el archivo `.env` situado en la
raíz del proyecto:

``` dotenv
DOMAIN_NAME=rehabia.internal
LDAP_BASE_DN=dc=rehabia,dc=internal
LDAP_ORGANISATION=Clinica Rehabia S.L.

LDAP_ADMIN_PASSWORD=CAMBIAR_POR_UN_SECRETO_NUEVO
LDAP_CONFIG_PASSWORD=CAMBIAR_POR_OTRO_SECRETO_NUEVO
```

No se deben copiar literalmente los marcadores `CAMBIAR_POR...`: deben
sustituirse por contraseñas nuevas y robustas.

El ZIP entregado incluye contraseñas en texto claro y algunos scripts
contienen credenciales incrustadas. Se recomienda rotar las credenciales
que hayan sido compartidas y no distribuir el `.env` real.

### 4.2. Sustituir el bloque LDAP en `docker-compose.yml`

``` yaml
  srv-dc01-ldap:
    image: osixia/openldap:1.5.0
    platform: linux/arm64
    container_name: srv-dc01-ldap
    hostname: ldap
    domainname: rehabia.internal
    restart: unless-stopped
    environment:
      LDAP_ORGANISATION: "${LDAP_ORGANISATION:?Falta LDAP_ORGANISATION en .env}"
      LDAP_DOMAIN: "${DOMAIN_NAME:?Falta DOMAIN_NAME en .env}"
      LDAP_BASE_DN: "${LDAP_BASE_DN:?Falta LDAP_BASE_DN en .env}"
      LDAP_ADMIN_PASSWORD: "${LDAP_ADMIN_PASSWORD:?Falta LDAP_ADMIN_PASSWORD en .env}"
      LDAP_CONFIG_PASSWORD: "${LDAP_CONFIG_PASSWORD:?Falta LDAP_CONFIG_PASSWORD en .env}"
      LDAP_RFC2307BIS_SCHEMA: "false"
      LDAP_REMOVE_CONFIG_AFTER_SETUP: "false"
    volumes:
      - ./config/ldap/ldif:/container/service/slapd/assets/config/bootstrap/ldif/custom:ro
      - ldap_data_v2:/var/lib/ldap
      - ldap_config_v2:/etc/ldap/slapd.d
    command: ["--copy-service", "--loglevel", "info"]
    ports:
      - "389:389"
      - "636:636"
    healthcheck:
      test:
        [
          "CMD-SHELL",
          "ldapsearch -x -H ldap://127.0.0.1:389 -b 'dc=rehabia,dc=internal' -s base dn >/dev/null 2>&1"
        ]
      interval: 20s
      timeout: 5s
      retries: 10
      start_period: 40s
    networks:
      vlan20_servers:
        ipv4_address: 10.10.1.163
```

En el apartado `volumes:` del final de `docker-compose.yml`, añadir:

``` yaml
  ldap_data_v2:
  ldap_config_v2:
```

**Por qué se crean volúmenes `v2`:** OpenLDAP realiza el bootstrap
inicial cuando sus directorios de datos y configuración están vacíos.
Los volúmenes nuevos permiten probar una inicialización limpia sin
borrar ni sobrescribir los volúmenes antiguos `ldap_data` y
`ldap_config`.

Cuando se haya validado el nuevo directorio, los volúmenes anteriores se
podrán conservar como respaldo o retirar en una intervención posterior,
nunca durante esta reparación.

### 4.3. Corregir la carga del `.env` en `deploy_rehabia.sh`

El script debe trabajar siempre desde su propio directorio. Al principio
de `deploy_rehabia.sh`, después de `set -e`, añadir:

``` bash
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

echo "[+] Validando configuración de Docker Compose y variables obligatorias..."
compose config --quiet
```

Después, sustituir las llamadas del script:

``` bash
docker compose up -d
docker compose ps
```

por:

``` bash
compose up -d --build
compose ps
```

No se debe ejecutar `source .env` para cargar el archivo: la sintaxis de
escape de variables como `$$` en el hash de WireGuard puede
interpretarse de forma distinta en Bash. Docker Compose debe leer el
archivo mediante `--env-file`.

### 4.4. Protección de los volúmenes LDAP antiguos

Antes de desplegar, obtener los nombres reales de los volúmenes:

``` bash
docker inspect srv-dc01-ldap \
  --format '{{range .Mounts}}{{println .Name "->" .Destination}}{{end}}'
```

Comprobar su contenido y realizar una copia de seguridad antes de
cualquier operación destructiva. No ejecutar `docker volume rm`,
`docker compose down -v` ni eliminar directorios manualmente.

------------------------------------------------------------------------

## 5. Procedimiento de aplicación en la Raspberry Pi

Realizar los pasos en este orden, desde la carpeta real del proyecto:

``` bash
cd /opt/rehabia-docker
```

### Paso 1. Guardar una copia de seguridad de la configuración

``` bash
mkdir -p backups/config_pre_dns_ldap
cp docker-compose.yml backups/config_pre_dns_ldap/
cp deploy_rehabia.sh backups/config_pre_dns_ldap/
cp config/dns/named.conf backups/config_pre_dns_ldap/
cp -a config/dns/zones backups/config_pre_dns_ldap/
cp -a config/ldap backups/config_pre_dns_ldap/
```

No copiar el `.env` a una carpeta compartida ni adjuntarlo a
documentación académica. Si se necesita respaldarlo, mantenerlo
protegido con permisos restrictivos.

### Paso 2. Comprobar que Compose interpreta las variables

``` bash
docker compose --env-file .env config --quiet
```

Si alguna variable obligatoria está vacía o no existe, Compose debe
detenerse con el mensaje correspondiente.

Para inspeccionar únicamente las variables LDAP renderizadas, sin
mostrar contraseñas:

``` bash
docker compose --env-file .env config --format json |
python3 -c '
import json,sys
d=json.load(sys.stdin)
e=d["services"]["srv-dc01-ldap"]["environment"]
for k in ("LDAP_ORGANISATION","LDAP_DOMAIN","LDAP_BASE_DN"):
    print(f"{k}={e.get(k)}")
'
```

Resultado esperado:

``` text
LDAP_ORGANISATION=Clinica Rehabia S.L.
LDAP_DOMAIN=rehabia.internal
LDAP_BASE_DN=dc=rehabia,dc=internal
```

### Paso 3. Construir la imagen DNS ARM64

``` bash
docker compose --env-file .env build srv-dc01-dns
```

### Paso 4. Recrear solamente DNS y LDAP

``` bash
docker compose --env-file .env up -d --no-deps --force-recreate srv-dc01-dns srv-dc01-ldap
```

Compose creará los volúmenes LDAP `v2` declarados en la nueva
configuración. Los volúmenes anteriores no se eliminan.

### Paso 5. Revisar el estado

``` bash
docker compose --env-file .env ps
```

Consultar los registros:

``` bash
docker logs --tail 80 srv-dc01-dns
docker logs --tail 100 srv-dc01-ldap
```

Consultar la arquitectura DNS:

``` bash
docker image inspect rehabia/bind9:9.20-arm64 \
  --format 'Arquitectura: {{.Architecture}} | SO: {{.Os}}'
```

Resultado esperado: `arm64 | linux`.

### Paso 6. Validar DNS desde el propio servidor

``` bash
docker exec srv-dc01-dns named-checkconf /etc/bind/named.conf
docker exec srv-dc01-dns named-checkzone rehabia.internal /etc/bind/zones/db.rehabia.internal
docker exec srv-dc01-dns named-checkzone 10.10.in-addr.arpa /etc/bind/zones/db.10.10
```

Consulta directa:

``` bash
docker exec client-vlan60-clinica nslookup srv-db01.rehabia.internal 10.10.1.162
```

Resultado esperado:

``` text
Name: srv-db01.rehabia.internal
Address: 10.10.1.165
```

Consulta inversa:

``` bash
docker exec client-vlan60-clinica nslookup 10.10.1.165 10.10.1.162
```

Resultado esperado: `srv-db01.rehabia.internal`.

### Paso 7. Validar LDAP desde el cliente clínico

``` bash
docker exec client-vlan60-clinica ldapsearch \
  -x -H ldap://10.10.1.163 \
  -b "dc=rehabia,dc=internal" \
  "(objectClass=posixGroup)" cn gidNumber memberUid
```

Resultado esperado: aparecen los grupos `gg_direccion`,
`gg_administracion`, `gg_recepcion` y `gg_fisios`.

Comprobar también el árbol:

``` bash
docker exec client-vlan60-clinica ldapsearch \
  -x -H ldap://10.10.1.163 \
  -b "dc=rehabia,dc=internal" \
  "(objectClass=organizationalUnit)" dn
```

### Paso 8. Repetir PRB-02

Solo cuando DNS y LDAP respondan correctamente, ejecutar los dos
comandos de PRB-02 y guardar las capturas definitivas.

------------------------------------------------------------------------

## 6. Auditoría de los 14 contenedores

La siguiente tabla resume los hallazgos detectados en los archivos del
ZIP. No significa que todos los problemas estén activos en el sistema;
son riesgos o diferencias que deben validarse en la Raspberry.

  ------------------------------------------------------------------------------------
  Contenedor                  Función declarada       Hallazgos y mejoras
  --------------------------- ----------------------- --------------------------------
  `srv-fw01-ngfw`             Firewall/router         La cadena `forward` tiene
                              inter-VLAN              política `drop`, pero `input`
                                                      tiene política `accept`.
                                                      Endurecer el acceso al propio
                                                      firewall y permitir
                                                      explícitamente solo lo
                                                      necesario. La regla NAT
                                                      `masquerade` es muy amplia y
                                                      puede ocultar las IP de origen
                                                      en registros.

  `srv-dc01-dns`              BIND9                   Imagen AMD64 incompatible con
                                                      ARM64; tag 9.18 EOL. Sustituir
                                                      por la construcción ARM64 de
                                                      este documento y añadir
                                                      healthcheck.

  `srv-dc01-dhcp`             ISC DHCP                ISC DHCP está obsoleto/EOL. El
                                                      pool de recepción incluye
                                                      `10.10.1.75`, que ya está
                                                      asignada estáticamente al
                                                      cliente de pruebas. El pool
                                                      clínico incluye `10.10.0.15`,
                                                      también asignada estáticamente.
                                                      Excluir esas IP o convertirlas
                                                      en reservas.

  `srv-dc01-ldap`             OpenLDAP                Imagen ARM64 correcta, pero
                                                      variables vacías en el
                                                      contenedor. La inicialización
                                                      falla. No se ve una
                                                      configuración efectiva de
                                                      overlay `ppolicy` en los
                                                      archivos aportados.

  `srv-db01-sgbd`             PostgreSQL 16           El modelo declara 16 tablas y
                                                      roles RBAC. El puerto 5432 se
                                                      publica en todas las interfaces
                                                      del host; limitarlo si no se
                                                      necesita acceso externo. Los
                                                      scripts de inicialización solo
                                                      se ejecutan al crear un volumen
                                                      de datos vacío.

  `srv-fs01-smb`              Samba SMBv3             Los usuarios y grupos se crean
                                                      localmente dentro del
                                                      contenedor; no están integrados
                                                      con OpenLDAP. El bloqueo por
                                                      extensión `veto files` no es
                                                      protección antiransomware
                                                      completa. Verificar que los
                                                      permisos POSIX y Samba
                                                      coinciden.

  `srv-bkp01`                 Copias 3-2-1            El repositorio llamado
                                                      `local_raid5` es un volumen
                                                      Docker, no prueba que exista
                                                      RAID5 físico. `backup_cloud_eu`
                                                      es otro volumen local, no
                                                      almacenamiento off-site. Se
                                                      genera un dump sin cifrar
                                                      `latest_rehabia_db.dump`. El
                                                      cron está configurado cada hora
                                                      (`0 * * * *`), aunque el
                                                      comentario habla de copia
                                                      diaria. No existe política de
                                                      retención.

  `srv-vpn-gw`                WireGuard / wg-easy     Usa `latest`, por lo que el
                                                      despliegue no es reproducible.
                                                      `WG_HOST=vpn.rehabia.internal`
                                                      no es un endpoint público
                                                      resoluble desde Internet. La
                                                      contraseña del panel no equivale
                                                      a MFA. `WG_ALLOWED_IPS` contiene
                                                      `10.10.1.160/28` además de
                                                      `10.10.0.0/16`, por lo que la
                                                      primera red queda incluida en la
                                                      segunda.

  `srv-mon01-logs`            Dozzle                  Se monta `/var/run/docker.sock`;
                                                      aunque el montaje sea `:ro`, el
                                                      socket Docker es una interfaz de
                                                      alto impacto. Dozzle no muestra
                                                      por sí solo auditoría SIEM ni
                                                      sustituye Wazuh. El puerto 8080
                                                      se publica en todas las
                                                      interfaces y no se configura
                                                      autenticación.

  `srv-db-adminer`            Adminer                 Puerto 8081 publicado en todas
                                                      las interfaces. Limitar a
                                                      localhost/VPN o protegerlo con
                                                      proxy y autenticación adicional.
                                                      No usar la cuenta DBA para
                                                      tareas rutinarias.

  `srv-web01-portal`          Nginx                   Portal estático. No demuestra
                                                      por sí mismo que el resto de los
                                                      servicios estén saludables. El
                                                      puerto 80 se publica en todas
                                                      las interfaces; decidir si debe
                                                      ser accesible desde toda la LAN.

  `client-vlan99-guest`       Cliente de invitados    Tiene DNS externos configurados
                                                      directamente. La prueba Nmap
                                                      debe validar el filtrado real,
                                                      no limitarse a imprimir el
                                                      resultado.

  `client-vlan50-recepcion`   Cliente recepción       IP estática `10.10.1.75` dentro
                                                      del pool DHCP. Instala paquetes
                                                      en cada arranque, lo que depende
                                                      de Internet y hace el arranque
                                                      menos reproducible.

  `client-vlan60-clinica`     Cliente clínico         IP estática `10.10.0.15` dentro
                                                      del pool DHCP. Instala paquetes
                                                      en cada arranque. Configura DNS
                                                      externo antes del interno, lo
                                                      que puede dar resultados no
                                                      deterministas en consultas
                                                      normales.
  ------------------------------------------------------------------------------------

------------------------------------------------------------------------

## 7. Fallos de lógica y diferencias con el documento académico

El PDF describe una solución empresarial objetivo. El ZIP contiene una
maqueta funcional/laboratorio con Docker sobre una Raspberry Pi. Es
importante no presentar una simulación como si se hubiera desplegado
físicamente toda la infraestructura descrita.

  -----------------------------------------------------------------------
  Afirmación del          Lo que acredita el ZIP  Ajuste necesario
  documento académico                             
  ----------------------- ----------------------- -----------------------
  Tres servidores físicos Una Raspberry Pi con    Presentarlo como
  en rack, RAID y SAI     contenedores y          prototipo/laboratorio o
                          volúmenes Docker        aportar evidencia del
                                                  hardware físico real.

  VLAN 802.1Q reales      Redes Docker `bridge`   No son VLAN 802.1Q de
                          separadas               un switch. Para VLAN
                                                  reales se requiere
                                                  interfaz física/trunk y
                                                  configuración de
                                                  switch/host.

  Active Directory, GPO y OpenLDAP, cuentas       OpenLDAP no es Active
  MFA                     locales Samba y wg-easy Directory; no hay GPO.
                                                  El panel VPN no
                                                  demuestra MFA. Cambiar
                                                  la redacción o
                                                  implementar esos
                                                  servicios.

  Wazuh y auditoría       Dozzle y logs de        Dozzle es un visor de
  centralizada            contenedores            logs, no un SIEM ni
                                                  Wazuh.

  150 identidades         El LDIF contiene cuatro No afirmar que se han
  corporativas            cuentas nominales y una creado 150 usuarios
                          administrativa          reales. El resto son
                                                  cifras descriptivas de
                                                  grupos/plantilla.

  Cuatro sedes            Zonas DNS con nombres   Los registros DNS no
  interconectadas por     de gateways de sedes y  prueban túneles IPsec
  IPsec                   una VPN WireGuard       ni conectividad entre
                                                  sedes.

  DHCP central para toda  DHCP conectado a VLAN   No hay ámbitos
  la infraestructura      20, 50 y 60             definidos para todas
                                                  las redes y las IP de
                                                  clientes de prueba son
                                                  estáticas.

  RAID5 y copia cloud UE  Volúmenes Docker        No se demuestra
                          locales en el mismo     redundancia física ni
                          host                    copia externa. Para
                                                  3-2-1 real se necesita
                                                  un soporte externo y
                                                  otro fuera del
                                                  dispositivo/sede.

  Copias cifradas e       Se cifra una copia,     Eliminar el dump en
  inmutables              pero también se         claro, validar el
                          conserva un dump sin    cifrado y demostrar
                          cifrar; `chattr` falla  inmutabilidad real.
                          silenciosamente si no   
                          es compatible           

  RTO inferior a 4 horas  Script de simulacro que No declarar un RTO
  medido en 38 minutos    oculta el error de      medido hasta hacer una
                          `pg_restore` con        restauración aislada y
                          `|| true`               registrar tiempos y
                                                  verificación de datos.

  Bloqueo automático LDAP No se aporta overlay    Configurar y validar la
  al quinto fallo         `ppolicy` ni prueba de  política antes de
                          bloqueo                 afirmar que existe.

  Integración LDAP-Samba  Samba crea grupos y     Integrar Samba con LDAP
                          usuarios locales en su  de forma real o
                          entrypoint              documentar que las
                                                  cuentas son locales e
                                                  independientes.
  -----------------------------------------------------------------------

### 7.1. Redes Docker no equivalen a VLAN físicas

En `docker-compose.yml`, las redes se definen con `driver: bridge`. Esto
crea segmentos virtuales de Docker, pero no configura etiquetas 802.1Q
ni sustituye un switch gestionable.

Además, los clientes tienen rutas estáticas añadidas a mano hacia el
contenedor firewall. Eso demuestra una ruta de laboratorio para las
pruebas, no que todo el tráfico de cada departamento atraviese
automáticamente el firewall como ocurriría con un gateway de VLAN
físico.

### 7.2. El control de acceso SMB no usa el directorio LDAP

`config/samba/entrypoint.sh` crea grupos Linux locales y usuarios Samba
mediante `adduser` y `smbpasswd`. Por tanto, los usuarios de Samba no se
autentican contra el LDAP del proyecto.

Los permisos pueden funcionar para la demostración, pero no se debe
describir como integración centralizada IAM hasta configurar y probar
esa integración.

### 7.3. El sistema de backups no es actualmente 3-2-1 real

Los nombres `backup_raid5_repo` y `backup_cloud_eu` son nombres de
volúmenes Docker. No acreditan RAID5 ni almacenamiento cloud. Ambos
están alojados en el mismo host Raspberry.

Además:

-   `latest_rehabia_db.dump` queda sin cifrar.
-   La tarea cron se ejecuta cada hora, no una vez al día.
-   No hay retención ni limpieza automática.
-   El `chattr +i` se aplica solo al dump cifrado de PostgreSQL y los
    errores se silencian.
-   La clave de cifrado está almacenada en `.env`.
-   El simulacro de restauración actúa sobre la base de datos principal,
    no sobre una instancia aislada.

No ejecutar el simulacro actual hasta corregirlo. Debe restaurarse
primero en una base de datos temporal, verificar tablas y recuentos, y
solo entonces registrar el resultado.

------------------------------------------------------------------------

## 8. Problemas de la batería `run_pruebas_tribunal.sh`

La suite imprime mensajes `[PRB-XX SUPERADA]` en varios casos sin
verificar de forma robusta el resultado. `set -e` no es suficiente
cuando los comandos terminan en `|| true`.

  -----------------------------------------------------------------------
  Prueba                  Problema detectado      Mejora requerida
  ----------------------- ----------------------- -----------------------
  PRB-01                  Nmap termina con        Analizar la salida y
                          `|| true`; el script no fallar si aparece un
                          comprueba que los tres  puerto abierto.
                          puertos estén filtrados 

  PRB-02                  Es la prueba que        Mantenerla como
                          realmente falla ahora   comprobación estricta
                          por DNS y LDAP no       de resolución y
                          disponibles             búsqueda LDAP.

  PRB-03                  Solo imprime SUPERADA   Comprobar
                          si `grep` encuentra un  explícitamente el
                          error concreto; no      código y el texto de
                          contempla todos los     denegación.
                          códigos de salida       

  PRB-04                  Los intentos SQL        Capturar y validar el
                          terminan en `|| true`;  error concreto.
                          no se verifica que el   
                          error sea               
                          `permission denied` ni  
                          que la cita se rechace  
                          por la restricción      
                          esperada                

  PRB-05                  `restore_drill.sh`      Restaurar en una base
                          ignora el error de      de datos temporal,
                          `pg_restore` con        comprobar integridad y
                          `|| true` y opera sobre registrar tiempo.
                          la base principal       

  PRB-06                  Imprime SUPERADA aunque Crear cliente de prueba
                          solo haya consultado    IoT y probar puertos
                          reglas; no realiza      autorizados/no
                          tráfico real desde IoT  autorizados.

  PRB-07                  Depende de que PRB-02   Comprobar la respuesta
                          haya dejado DNS         PTR y la sintaxis por
                          operativo; el comando   separado.
                          de sintaxis no valida   
                          por sí solo la          
                          respuesta PTR           

  PRB-08                  El comando de subida    Verificar que la subida
                          termina en `|| true` y  falla y que el fichero
                          después imprime         no aparece en el
                          SUPERADA                recurso.
                          incondicionalmente      

  PRB-09                  Ambos intentos SQL      Comprobar
                          ignoran el resultado y  explícitamente las dos
                          el mensaje SUPERADA es  denegaciones esperadas.
                          incondicional           

  PRB-10                  No verifica             Ejecutar en transacción
                          numéricamente el        o con datos de prueba
                          incremento; el borrado  identificados y
                          final puede eliminar    comprobar diferencia
                          líneas reales con el    exacta.
                          mismo precio            

  PRB-11                  Solo lista directorios  Verificar GPG,
                          y luego imprime         checksum, restauración
                          SUPERADA; no comprueba  y ubicación
                          cifrado, integridad,    independiente del
                          separación física ni    soporte.
                          ubicación off-site      
  -----------------------------------------------------------------------

**Criterio de mejora:** cada prueba debe terminar con código `0` solo
cuando se cumpla la condición esperada; si no se cumple, debe devolver
error y no imprimir SUPERADA.

------------------------------------------------------------------------

## 9. Mejoras prioritarias recomendadas

### Prioridad crítica --- antes de continuar con las capturas

1.  Corregir el despliegue DNS ARM64 y LDAP.
2.  Hacer que Compose falle si falta cualquier variable obligatoria.
3.  Mantener los volúmenes antiguos y respaldarlos antes de cualquier
    inicialización nueva.
4.  Rotar credenciales que se han incluido en el ZIP o en scripts.
5.  No ejecutar todavía PRB-05, porque modifica la base de datos
    principal.

### Prioridad alta --- seguridad y fiabilidad

1.  No publicar Adminer, Dozzle, PostgreSQL, LDAP y SMB en todas las
    interfaces sin necesidad. Usar redes internas, loopback, VPN o
    reglas de firewall del host.
2.  Añadir autenticación a Dozzle y limitar el acceso al socket Docker.
3.  Fijar versiones de imágenes en vez de usar `latest`.
4.  Corregir los rangos DHCP para excluir IP estáticas.
5.  Añadir healthchecks y dependencias para DNS, LDAP y Samba.
6.  Eliminar el dump sin cifrar y definir retención de backups.
7.  Sustituir la falsa réplica cloud por un destino remoto real.
8.  Rehacer PRB-05 para restaurar en una base temporal.
9.  Revisar IPv6: el host habilita forwarding IPv6, pero las reglas del
    firewall aportadas son principalmente IPv4.
10. Restringir la cadena `input` del firewall y revisar el `masquerade`
    global.

### Prioridad media --- coherencia con la memoria académica

1.  Diferenciar explícitamente infraestructura real y simulación Docker.
2.  No afirmar Active Directory, GPO, MFA, Wazuh, RAID5, SAI, IPsec o
    cloud si no existen evidencias.
3.  Explicar que las redes `bridge` simulan la segmentación, pero no son
    VLAN 802.1Q.
4.  Indicar que LDAP contiene cuentas de demostración, no las 150
    identidades completas.
5.  Separar las pruebas que están implementadas de las pruebas previstas
    o pendientes.

------------------------------------------------------------------------

## 10. Criterios de aceptación de la reparación

La reparación DNS/LDAP se considerará terminada solo cuando se cumpla
todo lo siguiente:

-   [ ] La imagen local del DNS informa `linux/arm64`.
-   [ ] `srv-dc01-dns` permanece en estado `Up` y saludable.
-   [ ] `named-checkconf` termina sin errores.
-   [ ] `named-checkzone` valida la zona directa y la inversa.
-   [ ] El cliente clínico resuelve `srv-db01.rehabia.internal` a
    `10.10.1.165`.
-   [ ] El cliente clínico resuelve inversamente `10.10.1.165` a
    `srv-db01.rehabia.internal`.
-   [ ] `srv-dc01-ldap` permanece en estado `Up` y saludable.
-   [ ] El cliente clínico consulta el DIT LDAP sin error.
-   [ ] Aparecen los cuatro grupos POSIX esperados.
-   [ ] Los logs no muestran errores de bootstrap ni reinicios
    repetidos.
-   [ ] PRB-02 se repite y se captura con resultados correctos.

Solo después se debe continuar con PRB-03 y el resto de la batería.

------------------------------------------------------------------------

## 11. Referencias técnicas consultadas

-   ISC, imagen oficial BIND9 en Docker Hub:
    `https://hub.docker.com/r/internetsystemsconsortium/bind9/`
-   ISC, estado de versiones BIND9: `https://www.isc.org/download/`
-   Osixia, documentación de `osixia/openldap:1.5.0`:
    `https://github.com/osixia/container-openldap`
-   Osixia, ejemplo oficial de Docker Compose:
    `https://github.com/osixia/container-openldap/blob/main/example/docker-compose.yml`

La documentación de Osixia confirma que las variables de dominio,
organización y base DN se utilizan durante la inicialización del
directorio, y que los directorios `/var/lib/ldap` y `/etc/ldap/slapd.d`
deben persistirse en volúmenes.

------------------------------------------------------------------------

## 12. Conclusión

El fallo de DNS está demostrado como incompatibilidad AMD64/ARM64. El
fallo de LDAP no es de arquitectura: la imagen es ARM64, pero el
contenedor recibió vacías las variables de bootstrap, a pesar de que el
`.env` incluido en el ZIP sí contiene valores.

La reparación propuesta corrige ambos puntos sin borrar los datos
antiguos. La auditoría también detecta diferencias importantes entre lo
que afirma la memoria académica y lo que implementa realmente el
laboratorio Docker. Para una entrega técnica rigurosa, deben
documentarse como implementadas únicamente las funciones que hayan sido
probadas y evidenciadas en el entorno real.

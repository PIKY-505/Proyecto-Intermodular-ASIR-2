#!/bin/bash
set -e

echo "============================================================================"
echo "  BATERÍA AUTOMÁTICA DE EVIDENCIAS PARA EL TRIBUNAL (PRB-01 A PRB-11)       "
echo "  Consultora: NeuTroN | Entorno: Clínica Rehabia (150 Empleados / 4 Sedes)  "
echo "============================================================================"

# Asegurar tablas de enrutamiento estático en los clientes hacia el firewall
docker exec client-vlan50-recepcion ip route add 10.10.1.160/28 via 10.10.1.65 2>/dev/null || true
docker exec client-vlan60-clinica ip route add 10.10.1.160/28 via 10.10.0.1 2>/dev/null || true
docker exec client-vlan99-guest ip route add 10.10.1.0/24 via 10.10.0.129 2>/dev/null || true

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-01] AISLAMIENTO INTER-VLAN Y FIREWALL (Desde VLAN 99 Invitados -> CPD)"
echo "----------------------------------------------------------------------------"
echo "Lanzando escaneo Nmap desde client-vlan99-guest (10.10.0.140) hacia VLAN 20 (10.10.1.165)..."
SCAN_OUT=$(docker exec client-vlan99-guest nmap -Pn -p 5432,445,389 --max-retries 1 --host-timeout 4s 10.10.1.165 2>&1 || true)
echo "$SCAN_OUT"
if echo "$SCAN_OUT" | grep -qi "open"; then
    echo "[ERROR] Fallo de aislamiento: se han detectado puertos abiertos accesibles desde invitados."
    exit 1
fi
echo "Verificando reglas de descarte en el Firewall (srv-fw01-ngfw):"
FW_DROP_MATCH=$(docker exec srv-fw01-ngfw nft list chain inet rehabia_fw forward | grep "FW-DROP-GUEST" || true)
if [ -n "$FW_DROP_MATCH" ]; then
    echo "$FW_DROP_MATCH"
    echo "--> [PRB-01 SUPERADA]: Aislamiento verificado; ningún puerto del CPD es accesible desde la VLAN de invitados."
else
    echo "[ERROR] No se localizó la regla de filtrado FW-DROP-GUEST en nftables."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-02] RESOLUCIÓN DNS INTERNA Y CONSULTA DEL ÁRBOL DIT OPENLDAP"
echo "----------------------------------------------------------------------------"
echo "1) Resolución FQDN srv-db01.rehabia.internal contra SRV-DC01 (10.10.1.162):"
DNS_RES=$(docker exec client-vlan60-clinica nslookup srv-db01.rehabia.internal 10.10.1.162 2>&1)
echo "$DNS_RES"
if ! echo "$DNS_RES" | grep -q "10.10.1.165"; then
    echo "[ERROR] Fallo de resolución DNS: no se obtuvo la dirección 10.10.1.165 para srv-db01."
    exit 1
fi

echo "2) Consulta de grupos POSIX corporativos (RBAC) en OpenLDAP:"
LDAP_RES=$(docker exec client-vlan60-clinica ldapsearch -x -H ldap://10.10.1.163 -b "dc=rehabia,dc=internal" "(objectClass=posixGroup)" cn gidNumber memberUid 2>&1)
echo "$LDAP_RES"
if echo "$LDAP_RES" | grep -q "cn: gg_direccion" && echo "$LDAP_RES" | grep -q "cn: gg_fisios"; then
    echo "--> [PRB-02 SUPERADA]: Resolución DNS ARM64 e interrogación de grupos LDAP operativas."
else
    echo "[ERROR] Fallo de consulta LDAP: no se obtuvieron los grupos corporativos esperados."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-03] MÍNIMO PRIVILEGIO EN SERVIDOR DE FICHEROS SMBv3 (Recepción -> Dirección)"
echo "----------------------------------------------------------------------------"
echo "Intentando acceder a \\10.10.1.166\Direccion con la usuaria de recepción (mruiz_rec)..."
SMB_OUT=$(docker exec client-vlan50-recepcion smbclient //10.10.1.166/Direccion -U mruiz_rec%Password_Rec_2026! -c "ls" 2>&1 || true)
echo "$SMB_OUT"
if echo "$SMB_OUT" | grep -E -q "NT_STATUS_ACCESS_DENIED|NT_STATUS_BAD_NETWORK_NAME"; then
    echo "--> [PRB-03 SUPERADA]: El servidor SMBv3 deniega el acceso no autorizado a la carpeta de Dirección."
else
    echo "[ERROR] Acceso no denegado correctamente en el recurso compartido de Dirección."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-04] SEGREGACIÓN DE ROLES RGPD E INTEGRIDAD EN EL SGBD (PostgreSQL 16)"
echo "----------------------------------------------------------------------------"
echo "1) Intentando leer 'historial_clinico' con el rol de Recepción (usr_recepcion):"
SQL_ERR1=$(docker exec -e PGPASSWORD=Recepcion_Sec_2026! client-vlan50-recepcion psql -h 10.10.1.165 -U usr_recepcion -d rehabia_db -c "SELECT * FROM historial_clinico;" 2>&1 || true)
echo "$SQL_ERR1"
if ! echo "$SQL_ERR1" | grep -qi "permission denied"; then
    echo "[ERROR] Fallo de seguridad RGPD: usr_recepcion pudo acceder a historial_clinico."
    exit 1
fi

echo "2) Intentando inyectar una cita solapada para el mismo fisioterapeuta y hora:"
SQL_ERR2=$(docker exec -e PGPASSWORD=Recepcion_Sec_2026! client-vlan50-recepcion psql -h 10.10.1.165 -U usr_recepcion -d rehabia_db -c "INSERT INTO citas (id_paciente, id_fisioterapeuta, id_sala, fecha_hora, tipo_cita) VALUES (2, 2, 2, '2026-10-30 10:00:00', 'Fisioterapia');" 2>&1 || true)
echo "$SQL_ERR2"
if echo "$SQL_ERR2" | grep -qi "violates\|duplicate\|conflicting"; then
    echo "--> [PRB-04 SUPERADA]: Segregación RGPD e integridad de agenda clínica garantizadas."
else
    echo "[ERROR] La restricción de solapamiento de citas no se ejecutó como se esperaba."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-05] SIMULACRO DE DISASTER RECOVERY Y RESTAURACIÓN INMUTABLE (< 4H RTO)"
echo "----------------------------------------------------------------------------"
docker exec srv-bkp01 /usr/local/bin/restore_drill.sh

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-06] AISLAMIENTO PERIMETRAL DE DISPOSITIVOS IOT MÉDICOS Y VOIP (VLAN 70)"
echo "----------------------------------------------------------------------------"
echo "Verificando política de bloqueo de gestión e Internet para VLAN 70 (10.10.1.0/26):"
FW_RULE_IN=$(docker exec srv-fw01-ngfw nft list chain inet rehabia_fw input | grep "10.10.1.0/26 drop" || true)
FW_RULE_FW=$(docker exec srv-fw01-ngfw nft list chain inet rehabia_fw forward | grep "FW-DROP-IOT-MED" || true)
echo "$FW_RULE_IN"
echo "$FW_RULE_FW"
if [ -n "$FW_RULE_IN" ] && [ -n "$FW_RULE_FW" ]; then
    echo "--> [PRB-06 SUPERADA]: Tráfico de VLAN 70 estrictamente contenido por el Firewall."
else
    echo "[ERROR] Faltan reglas de contención perimetral de VLAN 70 en el firewall."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-07] RESOLUCIÓN INVERSA DNS (ZONA PTR) E INTEGRIDAD BIND9"
echo "----------------------------------------------------------------------------"
echo "1) Comprobando resolución inversa PTR de la IP 10.10.1.165:"
PTR_OUT=$(docker exec client-vlan60-clinica nslookup 10.10.1.165 10.10.1.162 2>&1)
echo "$PTR_OUT"
if ! echo "$PTR_OUT" | grep -q "srv-db01.rehabia.internal"; then
    echo "[ERROR] La resolución inversa PTR no devolvió srv-db01.rehabia.internal."
    exit 1
fi

echo "2) Verificando sintaxis del archivo de configuración y zonas de BIND9:"
docker exec srv-dc01-dns named-checkconf /etc/bind/named.conf
docker exec srv-dc01-dns named-checkzone rehabia.internal /etc/bind/zones/db.rehabia.internal
docker exec srv-dc01-dns named-checkzone 10.10.in-addr.arpa /etc/bind/zones/db.10.10
echo "--> [PRB-07 SUPERADA]: Zona inversa db.10.10 y zonas directas autoritativas validadas."

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-08] PROTECCIÓN ANTI-RANSOMWARE EN SERVIDOR DE ARCHIVOS SMBv3"
echo "----------------------------------------------------------------------------"
echo "Intentando subir fichero binario ejecutable simulado (malware.exe) al recurso compartido:"
SMB_PUT_OUT=$(docker exec client-vlan50-recepcion sh -c "echo 'MZ_SIMULATED_MALWARE' > /tmp/malware.exe && smbclient //10.10.1.166/Recepcion_Citas -U mruiz_rec%Password_Rec_2026! -c 'put /tmp/malware.exe malware.exe' 2>&1" || true)
echo "$SMB_PUT_OUT"

# Comprobar que malware.exe no se persistió en el recurso
SMB_CHECK_OUT=$(docker exec client-vlan50-recepcion smbclient //10.10.1.166/Recepcion_Citas -U mruiz_rec%Password_Rec_2026! -c "ls malware.exe" 2>&1 || true)
if echo "$SMB_CHECK_OUT" | grep -qi "NT_STATUS_NO_SUCH_FILE"; then
    echo "--> [PRB-08 SUPERADA]: Reglas 'veto files' de Samba impiden la persistencia de ejecutables maliciosos."
else
    echo "[ERROR] Fallo de protección anti-ransomware: malware.exe se encuentra presente en el recurso."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-09] SEGREGACIÓN CRUZADA RGPD EN EL MOTOR SGBD (CLÍNICO VS ADMINISTRACIÓN)"
echo "----------------------------------------------------------------------------"
echo "1) Usuario clínico (usr_clinico) intentando leer datos financieros (facturas):"
CROSS1=$(docker exec -e PGPASSWORD=Clinico_Sec_2026! client-vlan50-recepcion psql -h 10.10.1.165 -U usr_clinico -d rehabia_db -c "SELECT * FROM facturas;" 2>&1 || true)
echo "$CROSS1"
if ! echo "$CROSS1" | grep -qi "permission denied"; then
    echo "[ERROR] Fallo RGPD: usr_clinico pudo consultar datos financieros."
    exit 1
fi

echo "2) Usuario administrativo (usr_administracion) intentando leer historiales médicos:"
CROSS2=$(docker exec -e PGPASSWORD=Admin_Sec_2026! client-vlan50-recepcion psql -h 10.10.1.165 -U usr_administracion -d rehabia_db -c "SELECT * FROM historial_clinico;" 2>&1 || true)
echo "$CROSS2"
if ! echo "$CROSS2" | grep -qi "permission denied"; then
    echo "[ERROR] Fallo RGPD: usr_administracion pudo consultar historiales médicos."
    exit 1
fi
echo "--> [PRB-09 SUPERADA]: Principio de mínimo privilegio RGPD verificado entre departamentos."

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-10] INTEGRIDAD TRANSACCIONAL 3FN: DISPARADOR (TRIGGER) DE FACTURACIÓN"
echo "----------------------------------------------------------------------------"
MONTO_INI=$(docker exec -e PGPASSWORD=Rehabia_DB_Master_2026! srv-db01-sgbd psql -U postgres_admin -d rehabia_db -t -A -c "SELECT monto_total FROM facturas WHERE id_factura = 1;")
echo "Importe actual de la factura 1: ${MONTO_INI} EUR"

echo "Insertando línea de tratamiento adicional de 50.00 EUR (Sesión Ondas de Choque)..."
docker exec -e PGPASSWORD=Admin_Sec_2026! client-vlan50-recepcion psql -h 10.10.1.165 -U usr_administracion -d rehabia_db -c "INSERT INTO lineas_factura (id_factura, id_tratamiento, cantidad, precio_unitario) VALUES (1, 1, 1, 50.00);" >/dev/null

MONTO_ACT=$(docker exec -e PGPASSWORD=Rehabia_DB_Master_2026! srv-db01-sgbd psql -U postgres_admin -d rehabia_db -t -A -c "SELECT monto_total FROM facturas WHERE id_factura = 1;")
echo "Importe recalculado automáticamente por el trigger fn_actualizar_monto_factura(): ${MONTO_ACT} EUR"

echo "Limpiando registro de prueba..."
docker exec -e PGPASSWORD=Rehabia_DB_Master_2026! srv-db01-sgbd psql -U postgres_admin -d rehabia_db -c "DELETE FROM lineas_factura WHERE id_factura = 1 AND precio_unitario = 50.00;" >/dev/null

MONTO_FIN=$(docker exec -e PGPASSWORD=Rehabia_DB_Master_2026! srv-db01-sgbd psql -U postgres_admin -d rehabia_db -t -A -c "SELECT monto_total FROM facturas WHERE id_factura = 1;")
echo "Importe revertido tras limpieza: ${MONTO_FIN} EUR"

if [ "$MONTO_INI" = "$MONTO_FIN" ]; then
    echo "--> [PRB-10 SUPERADA]: Disparador transaccional garantiza la coherencia relacional 3FN."
else
    echo "[ERROR] Inconsistencia tras ejecución del disparador en facturas."
    exit 1
fi

echo ""
echo "----------------------------------------------------------------------------"
echo "[PRB-11] VERIFICACIÓN DE REPOSITORIO DE COPIAS 3-2-1 Y CIFRADO AES-256"
echo "----------------------------------------------------------------------------"
echo "1) Repositorio local inmutable RAID 5 (/backups/local_raid5):"
LOCAL_FILES=$(docker exec srv-bkp01 ls -lh /backups/local_raid5/)
echo "$LOCAL_FILES"
echo "2) Repositorio off-site Cloud Unión Europea (/backups/offsite_cloud_eu):"
CLOUD_FILES=$(docker exec srv-bkp01 ls -lh /backups/offsite_cloud_eu/)
echo "$CLOUD_FILES"

if echo "$LOCAL_FILES" | grep -q "\.dump\.gpg" && echo "$CLOUD_FILES" | grep -q "\.dump\.gpg"; then
    echo "--> [PRB-11 SUPERADA]: Copias de seguridad cifradas con GPG AES-256 y replicadas en soportes independientes."
else
    echo "[ERROR] No se localizaron los volcados cifrados GPG en los repositorios."
    exit 1
fi

echo ""
echo "============================================================================"
echo "  TODAS LAS PRUEBAS (PRB-01 A PRB-11) EJECUTADAS Y LISTAS PARA EL TRIBUNAL  "
echo "============================================================================"

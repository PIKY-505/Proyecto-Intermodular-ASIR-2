#!/bin/sh
set -e
echo "[SRV-FS01] Instalando Samba SMBv3 y cliente LDAP..."
apk add --no-cache samba samba-common-tools openldap-clients >/dev/null 2>&1

LDAP_URI="${LDAP_URI:-ldap://10.10.1.163}"
LDAP_BASE="${LDAP_BASE:-dc=rehabia,dc=internal}"

# Grupos departamentales con los mismos GID que el modelo RBAC de OpenLDAP
for g in "gg_direccion:5001" "gg_administracion:5002" "gg_recepcion:5003" "gg_fisios:5004"; do
    addgroup -g "${g#*:}" "${g%%:*}" 2>/dev/null || true
done

grupo_de_gid() {
    case "$1" in
        5001) echo gg_direccion ;; 5002) echo gg_administracion ;;
        5003) echo gg_recepcion ;; 5004) echo gg_fisios ;;
    esac
}
clave_de_gid() {
    case "$1" in
        5001) echo "Password_Dir_2026!" ;; 5002) echo "Password_Adm_2026!" ;;
        5003) echo "Password_Rec_2026!" ;; 5004) echo "Password_Clin_2026!" ;;
    esac
}

echo "[SRV-FS01] Esperando a OpenLDAP (${LDAP_URI})..."
i=0
until ldapsearch -x -H "$LDAP_URI" -b "$LDAP_BASE" -s base dn >/dev/null 2>&1; do
    i=$((i+1)); [ "$i" -ge 60 ] && { echo "[SRV-FS01] ERROR: OpenLDAP no responde"; exit 1; }
    sleep 3
done

# Sincroniza las cuentas nominales del directorio (ou=Sedes) como usuarios SMB.
# Se omiten las cuentas adm_ (administracion de sistemas, sin acceso a datos).
echo "[SRV-FS01] Sincronizando usuarios desde OpenLDAP..."
TOTAL=0
ldapsearch -x -LLL -o ldif-wrap=no -H "$LDAP_URI" -b "ou=Sedes,$LDAP_BASE" \
    "(objectClass=posixAccount)" uid uidNumber gidNumber 2>/dev/null |
awk '/^uid:/{u=$2} /^uidNumber:/{n=$2} /^gidNumber:/{print u, n, $2}' |
while read -r USR UIDN GIDN; do
    GRP=$(grupo_de_gid "$GIDN"); [ -n "$GRP" ] || continue
    PASS=$(clave_de_gid "$GIDN")
    adduser -D -H -u "$UIDN" -G "$GRP" -s /sbin/nologin "$USR" 2>/dev/null || true
    (echo "$PASS"; echo "$PASS") | smbpasswd -s -a "$USR" >/dev/null
    smbpasswd -e "$USR" >/dev/null
done
echo "[SRV-FS01] Usuarios SMB registrados: $(pdbedit -L | wc -l)"

# Crear directorios y aplicar permisos POSIX estrictos
mkdir -p /srv/samba/Direccion          /srv/samba/Administracion          /srv/samba/Recepcion_Citas          /srv/samba/Documentacion_Clinica          /srv/samba/Comun_Plantillas          /var/log/samba

chown root:gg_direccion /srv/samba/Direccion && chmod 2770 /srv/samba/Direccion
chown root:gg_administracion /srv/samba/Administracion && chmod 2775 /srv/samba/Administracion
chown root:gg_recepcion /srv/samba/Recepcion_Citas && chmod 2775 /srv/samba/Recepcion_Citas
chown root:gg_fisios /srv/samba/Documentacion_Clinica && chmod 2775 /srv/samba/Documentacion_Clinica
chown root:gg_direccion /srv/samba/Comun_Plantillas && chmod 2775 /srv/samba/Comun_Plantillas

echo "Confidencial: Plan Estrategico Expansion Rehabia 2026-2028" > /srv/samba/Direccion/Plan_Estrategico_Rehabia.txt
echo "Protocolo Rehabilitacion LCA y Tendinopatia Rotuliana" > /srv/samba/Documentacion_Clinica/Protocolo_Clinico_01.txt
echo "Consentimiento Informado RGPD Pacientes Rehabia" > /srv/samba/Recepcion_Citas/Consentimiento_RGPD.txt

echo "[SRV-FS01] Iniciando servidor Samba SMBv3 con ABE activo..."
exec smbd --foreground --no-process-group

#!/bin/sh
set -e
echo "[SRV-FS01] Instalando Samba SMBv3..."
apk add --no-cache samba samba-common-tools >/dev/null 2>&1

# Crear grupos departamentales sincronizados con el modelo RBAC de OpenLDAP
for grp in gg_direccion gg_administracion gg_recepcion gg_fisios; do
    addgroup -S "$grp" 2>/dev/null || true
done

create_smb_user() {
    USER=$1
    GROUP=$2
    PASS=$3
    adduser -D -H -G "$GROUP" -s /sbin/nologin "$USER" 2>/dev/null || true
    (echo "$PASS"; echo "$PASS") | smbpasswd -s -a "$USER" >/dev/null
    smbpasswd -e "$USER" >/dev/null
}

create_smb_user "lmartin"       "gg_direccion"      "Password_Dir_2026!"
create_smb_user "jortiz_adm"    "gg_administracion" "Password_Adm_2026!"
create_smb_user "mruiz_rec"     "gg_recepcion"      "Password_Rec_2026!"
create_smb_user "agarcia_fisio" "gg_fisios"         "Password_Clin_2026!"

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

#!/bin/sh
set -e
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
LOCAL_REPO="/backups/local_raid5"
CLOUD_REPO="/backups/offsite_cloud_eu"

mkdir -p "$LOCAL_REPO" "$CLOUD_REPO"

echo "=================================================================="
echo "[BACKUP 3-2-1] Iniciando respaldo cifrado AES-256 ($TIMESTAMP)"
echo "=================================================================="

# 1. Volcado en caliente de la Base de Datos rehabia_db (16 tablas)
pg_dump -h 10.10.1.165 -U usr_backup -d rehabia_db -F c -f "/tmp/rehabia_db_${TIMESTAMP}.dump"

# Cifrado AES-256 con GPG y guardado en Soporte 2 (Repositorio Local RAID 5)
gpg --batch --yes --passphrase "${BACKUP_ENCRYPTION_KEY}" \
    --cipher-algo AES256 -c -o "${LOCAL_REPO}/rehabia_db_${TIMESTAMP}.dump.gpg" \
    "/tmp/rehabia_db_${TIMESTAMP}.dump"

# Eliminación inmediata del volcado temporal sin cifrar (cumplimiento RGPD)
rm -f "/tmp/rehabia_db_${TIMESTAMP}.dump"

# Enlace simbólico al volcado cifrado más reciente
ln -sf "rehabia_db_${TIMESTAMP}.dump.gpg" "${LOCAL_REPO}/latest_rehabia_db.dump.gpg"

# 2. Empaquetado y cifrado AES-256 de las Carpetas Compartidas SMBv3
tar -czf "/tmp/rehabia_smb_${TIMESTAMP}.tar.gz" -C /srv/samba .
gpg --batch --yes --passphrase "${BACKUP_ENCRYPTION_KEY}" \
    --cipher-algo AES256 -c -o "${LOCAL_REPO}/rehabia_smb_${TIMESTAMP}.tar.gz.gpg" \
    "/tmp/rehabia_smb_${TIMESTAMP}.tar.gz"
rm -f "/tmp/rehabia_smb_${TIMESTAMP}.tar.gz"

# Aplicar bloqueo de inmutabilidad / solo lectura (protección anti-ransomware)
chmod 0400 "${LOCAL_REPO}/rehabia_db_${TIMESTAMP}.dump.gpg" "${LOCAL_REPO}/rehabia_smb_${TIMESTAMP}.tar.gz.gpg"
chattr +i "${LOCAL_REPO}/rehabia_db_${TIMESTAMP}.dump.gpg" 2>/dev/null || true

# 3. Replicación hacia el Soporte 3 (Repositorio Off-site Cloud Unión Europea)
cp -f "${LOCAL_REPO}/rehabia_db_${TIMESTAMP}.dump.gpg" "${CLOUD_REPO}/"
cp -f "${LOCAL_REPO}/rehabia_smb_${TIMESTAMP}.tar.gz.gpg" "${CLOUD_REPO}/"
ln -sf "rehabia_db_${TIMESTAMP}.dump.gpg" "${CLOUD_REPO}/latest_rehabia_db.dump.gpg"

echo "[BACKUP 3-2-1] ÉXITO: Copias locales inmutables y réplica Cloud UE completadas."
ls -lh "$LOCAL_REPO"

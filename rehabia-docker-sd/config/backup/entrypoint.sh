#!/bin/sh
set -e
echo "[SRV-BKP01] Instalando gnupg, tar y utilidades de inmutabilidad (e2fsprogs-extra)..."
apk add --no-cache gnupg tar gzip e2fsprogs-extra >/dev/null 2>&1

chmod +x /usr/local/bin/backup_321.sh /usr/local/bin/restore_drill.sh 2>/dev/null || true

echo "[SRV-BKP01] Esperando a que PostgreSQL (10.10.1.165:5432) esté listo para aceptar conexiones..."
until pg_isready -h 10.10.1.165 -p 5432 -U postgres >/dev/null 2>&1; do
    sleep 2
done

echo "[SRV-BKP01] Ejecutando copia de seguridad 3-2-1 inicial al arrancar..."
/usr/local/bin/backup_321.sh || true

# Configurar cron diario (01:00 AM SGBD + Ficheros, 03:00 AM Replicación Cloud UE)
echo "0 * * * * /usr/local/bin/backup_321.sh >> /var/log/backup_321.log 2>&1" > /etc/crontabs/root

echo "[SRV-BKP01] Demonio crond iniciado. Repositorio 3-2-1 protegido."
exec crond -f -l 8

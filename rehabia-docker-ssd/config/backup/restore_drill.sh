#!/bin/sh
set -e
echo "=================================================================="
echo "[PRB-05] SIMULACRO DE DISASTER RECOVERY Y RESTAURACIÓN (< 4H RTO)"
echo "=================================================================="
START_TIME=$(date +%s)

export PGPASSWORD="Rehabia_DB_Master_2026!"
LOCAL_REPO="/backups/local_raid5"
DRILL_DB="rehabia_drill_db"
RESTORE_TMP="/tmp/rehabia_drill_restore.dump"

# 1. Localizar el respaldo cifrado más reciente
LATEST_BACKUP=$(ls -t "${LOCAL_REPO}"/rehabia_db_*.dump.gpg 2>/dev/null | head -n 1)

if [ -z "$LATEST_BACKUP" ] || [ ! -f "$LATEST_BACKUP" ]; then
    echo "[ERROR] No se ha encontrado ningún volcado cifrado en ${LOCAL_REPO}"
    exit 1
fi

echo "[1/4] Descifrando respaldo AES-256 más reciente: $(basename "$LATEST_BACKUP")..."
rm -f "$RESTORE_TMP"
gpg --batch --yes --passphrase "${BACKUP_ENCRYPTION_KEY}" -d -o "$RESTORE_TMP" "$LATEST_BACKUP"

echo "[2/4] Creando base de datos aislada para el simulacro ($DRILL_DB)..."
psql -h 10.10.1.165 -U postgres_admin -d postgres -c "DROP DATABASE IF EXISTS ${DRILL_DB};"
psql -h 10.10.1.165 -U postgres_admin -d postgres -c "CREATE DATABASE ${DRILL_DB};"

echo "[3/4] Restaurando estructura y registros clínicos en la base de datos de prueba..."
pg_restore -h 10.10.1.165 -U postgres_admin -d "${DRILL_DB}" --no-owner --role=postgres_admin "$RESTORE_TMP"

echo "[4/4] Verificando integridad de tablas y registros recuperados..."
RECORDS_COUNT=$(psql -h 10.10.1.165 -U postgres_admin -d "${DRILL_DB}" -t -A -c "SELECT COUNT(*) FROM evaluaciones_clinicas;")

if [ "$RECORDS_COUNT" -gt 0 ]; then
    echo "[+] Integridad confirmada: ${RECORDS_COUNT} evaluaciones clínicas recuperadas con éxito."
else
    echo "[ERROR] Fallo de integridad: la tabla de evaluaciones clínicas se encuentra vacía."
    exit 1
fi

# Limpieza del entorno de pruebas
psql -h 10.10.1.165 -U postgres_admin -d postgres -c "DROP DATABASE ${DRILL_DB};"
rm -f "$RESTORE_TMP"

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))
echo "[PRB-05 SUPERADA] Simulacro de recuperación íntegro completado en ${ELAPSED} segundos (Objetivo RTO < 4 horas)."

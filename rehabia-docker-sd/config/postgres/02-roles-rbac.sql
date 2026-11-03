-- ============================================================================
-- SEGURIDAD INTERNA DEL SGBD: ROLES Y PRIVILEGIOS DE MÍNIMO PRIVILEGIO (4.5.3)
-- ============================================================================

-- Creación de Roles departamentales y usuarios de conexión para pruebas
CREATE ROLE rol_clinico NOLOGIN;
CREATE ROLE rol_recepcion NOLOGIN;
CREATE ROLE rol_administracion NOLOGIN;
CREATE ROLE rol_dba_backup NOLOGIN;

CREATE USER usr_clinico WITH PASSWORD 'Clinico_Sec_2026!' IN ROLE rol_clinico;
CREATE USER usr_recepcion WITH PASSWORD 'Recepcion_Sec_2026!' IN ROLE rol_recepcion;
CREATE USER usr_administracion WITH PASSWORD 'Admin_Sec_2026!' IN ROLE rol_administracion;
CREATE USER usr_backup WITH PASSWORD 'Backup_Local_2026!' IN ROLE rol_dba_backup;

-- Revocar permisos públicos por defecto
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;

-- 1. Permisos para rol_clinico (105 Fisioterapeutas):
-- Accede a historiales, evaluaciones, planes, sesiones y pautas. PROHIBIDO facturación.
GRANT SELECT ON sedes, empleados, salas, pacientes, citas, tratamientos, ejercicios TO rol_clinico;
GRANT SELECT, INSERT, UPDATE ON historial_clinico, evaluaciones_clinicas, planes_tratamiento, sesiones_evolucion, pautas_ejercicios TO rol_clinico;
GRANT USAGE, SELECT ON SEQUENCE historial_clinico_id_historial_seq, evaluaciones_clinicas_id_evaluacion_seq, planes_tratamiento_id_plan_seq, sesiones_evolucion_id_sesion_seq, pautas_ejercicios_id_pauta_seq TO rol_clinico;

-- 2. Permisos para rol_recepcion (20 Recepción):
-- Gestiona altas de pacientes, citas y bonos. PROHIBIDO leer historial_clinico ni evaluaciones_clinicas (RGPD).
GRANT SELECT ON sedes, empleados, salas, tratamientos TO rol_recepcion;
GRANT SELECT, INSERT, UPDATE ON pacientes, citas, bonos_paciente TO rol_recepcion;
GRANT USAGE, SELECT ON SEQUENCE pacientes_id_paciente_seq, citas_id_cita_seq, bonos_paciente_id_bono_seq TO rol_recepcion;

-- 3. Permisos para rol_administracion (15 Administración):
-- Gestiona facturas, líneas de factura, pagos y catálogo. PROHIBIDO leer historial_clinico (RGPD).
GRANT SELECT ON sedes, pacientes, bonos_paciente TO rol_administracion;
GRANT SELECT, INSERT, UPDATE ON tratamientos, facturas, lineas_factura, pagos TO rol_administracion;
GRANT USAGE, SELECT ON SEQUENCE tratamientos_id_tratamiento_seq, facturas_id_factura_seq, lineas_factura_id_linea_seq, pagos_id_pago_seq TO rol_administracion;

-- 4. Permisos para rol_dba_backup (Copias de seguridad automatizadas)
GRANT CONNECT ON DATABASE rehabia_db TO rol_dba_backup;
GRANT USAGE ON SCHEMA public TO rol_dba_backup;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_dba_backup;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO rol_dba_backup;

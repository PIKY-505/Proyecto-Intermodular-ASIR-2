-- ============================================================================
-- ESQUEMA RELACIONAL EN 3FN (16 TABLAS) - CLÍNICA REHABIA (rehabia_db)
-- ============================================================================

-- MÓDULO 1: ESTRUCTURA CORPORATIVA, PERSONAL Y PACIENTES (4 TABLAS)
CREATE TABLE sedes (
    id_sede SERIAL PRIMARY KEY,
    nombre_sede VARCHAR(50) NOT NULL UNIQUE,
    direccion VARCHAR(150) NOT NULL,
    telefono VARCHAR(20) NOT NULL
);

CREATE TABLE empleados (
    id_empleado SERIAL PRIMARY KEY,
    id_sede_base INT NOT NULL REFERENCES sedes(id_sede) ON DELETE RESTRICT ON UPDATE CASCADE,
    dni VARCHAR(15) NOT NULL UNIQUE,
    nombre_apellidos VARCHAR(120) NOT NULL,
    rol_departamento VARCHAR(30) NOT NULL CHECK (rol_departamento IN ('Clinico', 'Recepcion', 'Administracion', 'Direccion')),
    especialidad VARCHAR(80),
    num_colegiado VARCHAR(30) UNIQUE,
    telefono VARCHAR(20) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE salas (
    id_sala SERIAL PRIMARY KEY,
    id_sede INT NOT NULL REFERENCES sedes(id_sede) ON DELETE RESTRICT ON UPDATE CASCADE,
    nombre_sala VARCHAR(50) NOT NULL,
    equipamiento_sala TEXT,
    CONSTRAINT uq_sala_por_sede UNIQUE (id_sede, nombre_sala)
);

CREATE TABLE pacientes (
    id_paciente SERIAL PRIMARY KEY,
    dni VARCHAR(15) NOT NULL UNIQUE,
    nombre_apellidos VARCHAR(120) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    direccion VARCHAR(150) NOT NULL,
    numero_emergencia VARCHAR(20) NOT NULL,
    fecha_ingreso DATE NOT NULL DEFAULT CURRENT_DATE,
    fecha_alta DATE,
    bloqueado_rgpd BOOLEAN NOT NULL DEFAULT FALSE
);

-- MÓDULO 2: AGENDA Y CITAS (1 TABLA)
CREATE TABLE citas (
    id_cita SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL REFERENCES pacientes(id_paciente) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_fisioterapeuta INT NOT NULL REFERENCES empleados(id_empleado) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_sala INT NOT NULL REFERENCES salas(id_sala) ON DELETE RESTRICT ON UPDATE CASCADE,
    fecha_hora TIMESTAMP NOT NULL,
    tipo_cita VARCHAR(50) NOT NULL,
    estado_cita VARCHAR(20) NOT NULL DEFAULT 'Programada' CHECK (estado_cita IN ('Programada', 'Realizada', 'Cancelada', 'No_Asiste')),
    CONSTRAINT uq_fisio_agenda UNIQUE (id_fisioterapeuta, fecha_hora),
    CONSTRAINT uq_sala_agenda UNIQUE (id_sala, fecha_hora)
);

-- MÓDULO 3: HISTORIAL CLÍNICO Y EVALUACIÓN - DATOS SENSIBLES RGPD (2 TABLAS)
CREATE TABLE historial_clinico (
    id_historial SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL UNIQUE REFERENCES pacientes(id_paciente) ON DELETE RESTRICT ON UPDATE CASCADE,
    antecedentes_medicos TEXT,
    alergias_contraindicaciones TEXT
);

CREATE TABLE evaluaciones_clinicas (
    id_evaluacion SERIAL PRIMARY KEY,
    id_historial INT NOT NULL REFERENCES historial_clinico(id_historial) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_cita INT NOT NULL REFERENCES citas(id_cita) ON DELETE RESTRICT ON UPDATE CASCADE,
    motivo_consulta TEXT NOT NULL,
    diagnostico_fisioterapeutico TEXT NOT NULL
);

-- MÓDULO 4: TRATAMIENTOS, PLANES, EVOLUCIÓN Y EJERCICIOS (5 TABLAS)
CREATE TABLE tratamientos (
    id_tratamiento SERIAL PRIMARY KEY,
    nombre_tratamiento VARCHAR(100) NOT NULL UNIQUE,
    precio DECIMAL(8,2) NOT NULL CHECK (precio > 0)
);

CREATE TABLE planes_tratamiento (
    id_plan SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL REFERENCES pacientes(id_paciente) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_fisioterapeuta INT NOT NULL REFERENCES empleados(id_empleado) ON DELETE RESTRICT ON UPDATE CASCADE,
    fecha_inicio DATE NOT NULL,
    fecha_fin_estimada DATE,
    objetivo_general TEXT NOT NULL,
    CONSTRAINT chk_fechas_plan CHECK (fecha_fin_estimada IS NULL OR fecha_fin_estimada >= fecha_inicio)
);

CREATE TABLE sesiones_evolucion (
    id_sesion SERIAL PRIMARY KEY,
    id_plan INT NOT NULL REFERENCES planes_tratamiento(id_plan) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_cita INT NOT NULL UNIQUE REFERENCES citas(id_cita) ON DELETE RESTRICT ON UPDATE CASCADE,
    tecnicas_aplicadas TEXT NOT NULL
);

CREATE TABLE ejercicios (
    id_ejercicio SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    zona_corporal VARCHAR(60) NOT NULL,
    instrucciones TEXT NOT NULL
);

CREATE TABLE pautas_ejercicios (
    id_pauta SERIAL PRIMARY KEY,
    id_plan INT NOT NULL REFERENCES planes_tratamiento(id_plan) ON DELETE CASCADE ON UPDATE CASCADE,
    id_ejercicio INT NOT NULL REFERENCES ejercicios(id_ejercicio) ON DELETE RESTRICT ON UPDATE CASCADE,
    series INT NOT NULL CHECK (series > 0),
    repeticiones INT NOT NULL CHECK (repeticiones > 0)
);

-- MÓDULO 5: FACTURACIÓN, BONOS Y COBROS (4 TABLAS)
CREATE TABLE bonos_paciente (
    id_bono SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL REFERENCES pacientes(id_paciente) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_tratamiento INT NOT NULL REFERENCES tratamientos(id_tratamiento) ON DELETE RESTRICT ON UPDATE CASCADE,
    sesiones_totales INT NOT NULL CHECK (sesiones_totales > 0),
    sesiones_restantes INT NOT NULL CHECK (sesiones_restantes >= 0),
    fecha_compra DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE facturas (
    id_factura SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL REFERENCES pacientes(id_paciente) ON DELETE RESTRICT ON UPDATE CASCADE,
    numero_factura VARCHAR(30) NOT NULL UNIQUE,
    fecha_emision DATE NOT NULL DEFAULT CURRENT_DATE,
    monto_total DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    estado VARCHAR(20) NOT NULL DEFAULT 'Pendiente' CHECK (estado IN ('Pendiente', 'Pagada', 'Anulada'))
);

CREATE TABLE lineas_factura (
    id_linea SERIAL PRIMARY KEY,
    id_factura INT NOT NULL REFERENCES facturas(id_factura) ON DELETE CASCADE ON UPDATE CASCADE,
    id_tratamiento INT NOT NULL REFERENCES tratamientos(id_tratamiento) ON DELETE RESTRICT ON UPDATE CASCADE,
    id_bono INT REFERENCES bonos_paciente(id_bono) ON DELETE SET NULL ON UPDATE CASCADE,
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_unitario DECIMAL(8,2) NOT NULL CHECK (precio_unitario >= 0)
);

CREATE TABLE pagos (
    id_pago SERIAL PRIMARY KEY,
    id_factura INT NOT NULL REFERENCES facturas(id_factura) ON DELETE RESTRICT ON UPDATE CASCADE,
    fecha_pago DATE NOT NULL DEFAULT CURRENT_DATE,
    importe DECIMAL(10,2) NOT NULL CHECK (importe > 0),
    metodo_pago VARCHAR(20) NOT NULL CHECK (metodo_pago IN ('Tarjeta', 'Transferencia', 'Efectivo'))
);

-- ============================================================================
-- ÍNDICES B-TREE DE RENDIMIENTO (PUNTO 4.5.2)
-- ============================================================================
CREATE INDEX idx_pacientes_dni ON pacientes(dni);
CREATE INDEX idx_citas_fecha ON citas(fecha_hora);
CREATE INDEX idx_facturas_num_estado ON facturas(numero_factura, estado);

-- ============================================================================
-- TRIGGERS TRANSACCIONALES PARA GARANTIZAR 3FN SIN INCONSISTENCIAS
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_actualizar_monto_factura()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE facturas
    SET monto_total = COALESCE((
        SELECT SUM(cantidad * precio_unitario)
        FROM lineas_factura
        WHERE id_factura = COALESCE(NEW.id_factura, OLD.id_factura)
    ), 0.00)
    WHERE id_factura = COALESCE(NEW.id_factura, OLD.id_factura);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_recalcular_total_factura
AFTER INSERT OR UPDATE OR DELETE ON lineas_factura
FOR EACH ROW EXECUTE FUNCTION fn_actualizar_monto_factura();

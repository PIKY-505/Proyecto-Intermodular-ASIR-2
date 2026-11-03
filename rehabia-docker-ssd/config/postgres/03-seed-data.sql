-- ============================================================================
-- DATOS DE SEMILLA OFICIALES - CLÍNICA REHABIA (4 SEDES)
-- ============================================================================

INSERT INTO sedes (nombre_sede, direccion, telefono) VALUES
('Bilbao', 'Gran Via Don Diego Lopez de Haro 45, Bilbao', '944100100'),
('Barakaldo', 'Herriko Plaza 12, Barakaldo', '944200200'),
('Getxo', 'Calle Mayor 18, Las Arenas - Getxo', '944300300'),
('Durango', 'Ezkurdi Plaza 8, Durango', '944400400');

INSERT INTO empleados (id_sede_base, dni, nombre_apellidos, rol_departamento, especialidad, num_colegiado, telefono, activo) VALUES
(1, '16050001A', 'Lucas Martin', 'Direccion', NULL, NULL, '600100001', TRUE),
(1, '16050002B', 'Ane Garcia', 'Clinico', 'Fisioterapia Deportiva y Suelo Pelvico', 'COL-BIZ-4512', '600100002', TRUE),
(1, '16050003C', 'Marta Ruiz', 'Recepcion', NULL, NULL, '600100003', TRUE),
(1, '16050004D', 'Jon Ortiz', 'Administracion', NULL, NULL, '600100004', TRUE),
(2, '16050005E', 'Iker Etxebarria', 'Clinico', 'Rehabilitacion Traumatologica', 'COL-BIZ-4890', '600200001', TRUE),
(3, '16050006F', 'Amaia Aguirre', 'Clinico', 'Fisioterapia Neurologica', 'COL-BIZ-5011', '600300001', TRUE),
(4, '16050007G', 'Gorka Bilbao', 'Clinico', 'Terapia Manual y Punción Seca', 'COL-BIZ-5120', '600400001', TRUE);

INSERT INTO salas (id_sede, nombre_sala, equipamiento_sala) VALUES
(1, 'Box 1 - Bilbao', 'Camilla hidraulica, Ecografo musculoesqueletico, Electroterapia'),
(1, 'Gimnasio Rehabilitacion - Bilbao', 'Poleas, Bicicleta ergometrica, Espalderas, Bosu'),
(2, 'Box 1 - Barakaldo', 'Camilla electrica, Ultrasonidos, Magnetoterapia'),
(3, 'Box 1 - Getxo', 'Camilla hidraulica, Diatermia INDIBA'),
(4, 'Box 1 - Durango', 'Camilla electrica, Ondas de choque');

INSERT INTO pacientes (dni, nombre_apellidos, fecha_nacimiento, direccion, numero_emergencia, fecha_ingreso) VALUES
('78900111X', 'Unai Mendoza', '1988-05-14', 'Alameda Urquijo 22, Bilbao', '611223344', '2026-09-10'),
('78900222Y', 'Nerea Larrinaga', '1995-11-03', 'Avenida Libertad 10, Barakaldo', '622334455', '2026-10-01');

INSERT INTO historial_clinico (id_paciente, antecedentes_medicos, alergias_contraindicaciones) VALUES
(1, 'Rotura parcial previa del ligamento cruzado anterior (LCA) rodilla derecha en 2023.', 'Alergia al ibuprofeno (AINEs) y al esparadrapo con latex.'),
(2, 'Hernia discal L4-L5 diagnosticada por RMN.', 'Portadora de implante metálico lumbar (Contraindicada diatermia profunda en zona lumbar).');

INSERT INTO citas (id_paciente, id_fisioterapeuta, id_sala, fecha_hora, tipo_cita, estado_cita) VALUES
(1, 2, 1, '2026-10-30 10:00:00', 'Valoracion Inicial y Ecografia', 'Realizada'),
(2, 5, 3, '2026-10-30 11:00:00', 'Sesion Rehabilitacion Columna', 'Programada');

INSERT INTO evaluaciones_clinicas (id_historial, id_cita, motivo_consulta, diagnostico_fisioterapeutico) VALUES
(1, 1, 'Dolor agudo en cara anterior de rodilla derecha tras carrera continua.', 'Tendinopatia rotuliana proximal con inestabilidad funcional residual.');

INSERT INTO tratamientos (nombre_tratamiento, precio) VALUES
('Sesion Fisioterapia Avanzada (50 min)', 45.00),
('Sesion Readaptacion Deportiva con Ecografia', 55.00),
('Bono 5 Sesiones Fisioterapia General', 200.00);

INSERT INTO planes_tratamiento (id_paciente, id_fisioterapeuta, fecha_inicio, fecha_fin_estimada, objetivo_general) VALUES
(1, 2, '2026-10-30', '2026-12-15', 'Eliminar dolor tendinoso y recuperar fuerza excéntrica de cuádriceps sin dolor.');

INSERT INTO sesiones_evolucion (id_plan, id_cita, tecnicas_aplicadas) VALUES
(1, 1, 'Electrolisis percutanea intratisular (EPI) ecoguiada y terapia manual miofascial.');

INSERT INTO ejercicios (nombre, zona_corporal, instrucciones) VALUES
('Sentadilla Excéntrica en Cuña Declinada', 'Rodilla / Cuádriceps', 'Bajar lentamente en 4 segundos sobre la pierna afectada en tabla inclinada 25 grados.');

INSERT INTO pautas_ejercicios (id_plan, id_ejercicio, series, repeticiones) VALUES
(1, 1, 3, 12);

INSERT INTO bonos_paciente (id_paciente, id_tratamiento, sesiones_totales, sesiones_restantes, fecha_compra) VALUES
(1, 3, 5, 4, '2026-10-30');

INSERT INTO facturas (id_paciente, numero_factura, fecha_emision, estado) VALUES
(1, 'REH-2026-00001', '2026-10-30', 'Pagada');

INSERT INTO lineas_factura (id_factura, id_tratamiento, id_bono, cantidad, precio_unitario) VALUES
(1, 3, 1, 1, 200.00);

INSERT INTO pagos (id_factura, fecha_pago, importe, metodo_pago) VALUES
(1, '2026-10-30', 200.00, 'Tarjeta');

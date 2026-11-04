# <u>Intermodular 1º Trimestre 2º Año</u>

**Participantes**: Germán Diez, Alvaro Gonzalez y Adrián Piqueras **Profesor**: Macarena Llamas **Módulos**: Redes, SAD, ASO y ASGBD

# ÍNDICE

**ÍNDICE..................................................................................................................................... 2**
**Introducción........................................................................................................................... 3**
**Contextualización del Cliente: Clínica Rehabia............................................................ 4**
Resumen Ejecutivo para Dirección (Explicación sin tecnicismos)..................................... 5
**Matriz de Traducción de Consultoría............................................................................. 5**

**1. Objetivos............................................................................................................................. 6**
1.1. Objetivos Estratégicos de Negocio............................................................................. 6
1.1.1. Escalabilidad y Expansión..................................................................................6
1.1.2. Cumplimiento Estricto del RGPD para Datos Médicos...................................... 6
1.1.3. Teletrabajo y Movilidad Segura.......................................................................... 6
1.1.4. Resiliencia Operativa......................................................................................... 6
1.2. Objetivos Técnicos de Arquitectura.............................................................................7
1.2.1. Segmentación Avanzada por VLAN................................................................... 7
1.2.2. Centralización de Servicios IAM y Active Directory............................................7
1.2.3. Normalización e Integridad del SGBD................................................................7
1.2.4. Redundancia e Inmutabilidad de Backups......................................................... 7
**2. Planificación de desarrollo............................................................................................... 7**
**2.1. Arquitectura Secuencial de Ejecución (Pirámide de Despliegue)........................ 7**
**2.2. Matriz de Asignación de Responsabilidades del Equipo Consultor.................... 8**
3. Planificación de Pruebas y Validación..................................................................................9
3.1. Criterios de Aceptación y Parámetros de Auditoría.................................................... 9
3.2. Batería de Pruebas, Simulacros y Evidencias de Restauración................................. 9
**4. Desarrollo Técnico............................................................................................................. 9**
4.1. Auditoría e Inventario de la Infraestructura Inicial....................................................... 9
4.1.1. Purga del Hardware Heredado...........................................................................9
4.1.2. Propuesta de Adquisición y Reasignación....................................................... 10
4.1.3. Consolidación del Inventario Inicial Auditado................................................... 11
4.2. Diseño de Red y Comunicaciones............................................................................ 11
4.2.1. Topología Física y Lógica................................................................................. 11
4.2.2. Plan de Direccionamiento IP (VLSM / CIDR)................................................... 12
4.2.3. Servicios de Red Centralizados (DHCP y DNS).............................................. 13
4.2.4. Conectividad Inter-sedes y Acceso Remoto Seguro (VPN)............................. 13
4.3. Propuesta de Hardware y Equipamiento...................................................................14
4.3.1. Análisis de Perfiles de Usuario (Presencial vs. Teletrabajo)............................ 14
4.3.2. Equipos de Usuario y Estaciones de Trabajo...................................................14
4.3.3. Infraestructura de Servidores (Bare Metal / Rack)........................................... 14
4.3.4. Protección Eléctrica (SAI) y Eficiencia Energética........................................... 15
4.3.5. Virtualización Ligera sobre Raspberry Pi 5...................................................... 15
4.4. Infraestructura de Sistemas e Identidades................................................................16
4.4.1. Gestión Centralizada de Identidades (OpenLDAP)..........................................16
4.4.2. Estructuración de Unidades Organizativas (OUs), Usuarios y Grupos............ 16

4.4.3. Políticas Directivas: Seguridad, Accesos y Ahorro Energético........................ 16
4.4.3. Políticas Directivas: Seguridad, Accesos y Ahorro Energético........................ 16
4.4.4. Almacenamiento Centralizado y Permisos de Carpetas Compartidas.............17
4.4.5. Monitorización Proactiva de Servidores y Servicios.........................................17
4.5. Administración de Base de Datos (SGBD)................................................................17
4.5.1. Modelo Relacional y Normalización de Datos.................................................. 17
4.5.2. Implementación de Consultas e Integridad Referencial................................... 21
4.5.3. Control de Accesos y Roles en el SGBD (Mínimo Privilegio).......................... 22
4.5.4. Mantenimiento y Respaldos de la Base de Datos............................................22
4.6. Seguridad, Continuidad de Negocio y Cumplimiento Normativo (RGPD).................23
4.6.1. Análisis de Riesgos y Matriz de Controles....................................................... 23
4.6.2. Plan de Copias de Seguridad (Estrategia 3-2-1 y RAID)................................. 24
4.6.3. Procedimientos de Restauración y Pruebas de Desastre................................ 24
4.6.4. Registro de Accesos, Trazabilidad y Política de Borrado de Datos................. 24
**5. Pruebas............................................................................................................................. 25**
6. Conclusiones......................................................................................................................25
6.1. Grado de Cumplimiento de Objetivos y Alcance del Proyecto..................................25
6.2. Roadmap de Evolución y Mejora Continua (6 - 12 - 24 Meses)................................26
**7. Bibliografía y Normativas Referenciadas...................................................................... 26**
# Introducción

NeuTroN es una empresa dedicada a la consultoría tecnológica, especializada en el análisis, la mejora, la gestión de infraestructuras y servicios informáticos empresariales. Su actividad se centra en optimizar las comunicaciones, administrar los sistemas informáticos, diseñar, gestionar bases de datos y garantizar la seguridad de la información, con el objetivo de mejorar la eficiencia operativa y facilitar el crecimiento de las organizaciones.

En el ámbito de las comunicaciones, se realiza una auditoría de la infraestructura de red para evaluar su topología, configuración, direccionamiento IP, servicios de red y mecanismos de acceso remoto. A partir de este análisis, se identifican posibles deficiencias y se proponen mejoras orientadas a optimizar la conectividad, prevenir conflictos de direccionamiento, facilitar la comunicación entre dispositivos y garantizar una infraestructura eficiente, segura y escalable.

En cuanto a la administración de sistemas, se lleva a cabo un inventario de los equipos y componentes de la infraestructura para conocer su estado inicial. A partir de esta evaluación, se identifican las necesidades de actualización, mantenimiento y mejora del rendimiento, así como las medidas necesarias para centralizar la gestión de usuarios, permisos y recursos compartidos. Asimismo, se contempla la monitorización de los servicios para facilitar la detección y resolución de incidencias.

Respecto a la gestión de bases de datos, se ofrece el diseño e implementación de nuevas soluciones cuando no existe una infraestructura previa, así como la revisión y optimización de las ya establecidas. Estas actuaciones se orientan a mejorar la organización de los datos

y evitar duplicidades además de sugerir medidas de seguridad física adecuadas para proteger la información empresarial.

Por último, la seguridad informática constituye un componente transversal de todos los servicios. Se evalúan los riesgos de la infraestructura y se proponen medidas de protección para preservar la confidencialidad, integridad y disponibilidad de la información. También se contemplan la gestión de permisos, las copias de seguridad, los procedimientos de recuperación ante incidentes y la aplicación de medidas relacionadas con el cumplimiento del Reglamento General de Protección de Datos (RGPD), con el fin de reducir las vulnerabilidades y favorecer la continuidad del negocio.

## Contextualización del Cliente: Clínica Rehabia

El presente proyecto aborda la transformación tecnológica de Rehabia, una entidad sanitaria especializada en fisioterapia y rehabilitación en fase de expansión. Rehabia opera una clínica principal en Bilbao y tres centros periféricos ubicados en Barakaldo, Getxo y Durango. Su plantilla está integrada por 150 trabajadores distribuidos entre sus cuatro sedes de la siguiente manera: Bilbao cuenta con 75 empleados (55 en Atención Clínica, 9 en Recepción, 7 en Administración y 4 en Dirección), Barakaldo con 30 (19 en Clínica, 4 en Recepción, 3 en Administración y 4 en Dirección), Getxo con 25 (17 en Clínica, 4 en Recepción, 3 en Administración y 1 en Dirección) y Durango con 20 (14 en Clínica, 3 en Recepción, 2 en Administración y 1 en Dirección).

- **Atención Clínica:** 105 profesionales sanitarios y fisioterapeutas (55 en Bilbao, 19 en Barakaldo, 17 en Getxo y 14 en Durango).
- **Recepción y Gestión de Pacientes:** 20 empleados dedicados a la atención en mostrador y citas (9 en Bilbao, 4 en Barakaldo, 4 en Getxo y 3 en Durango).
- **Administración y Facturación:** 15 empleados encargados de la gestión económica y contable (7 en Bilbao, 3 en Barakaldo, 3 en Getxo y 2 en Durango).
- **Coordinación y Dirección:** 10 responsables con movilidad entre sedes y modalidad de teletrabajo (4 en Bilbao, 4 en Barakaldo, 1 en Getxo y 1 en Durango).

|Sede|Atención Clínica|Recepción|Administración|Dirección|Total Sede|
|---|---|---|---|---|---|
|Bilbao|55|9|7|4|75|
|Barakaldo|19|4|3|4|30|
|Getxo|17|4|3|1|25|
|Durango|14|3|2|1|20|
|Total General|105|20|15|10|150|

## Resumen Ejecutivo para Dirección (Explicación sin tecnicismos)

- **Situación actual y riesgos para el negocio:** Actualmente, todos los ordenadores de las clínicas están conectados en un mismo espacio sin separaciones ("como un enchufe grande"), anotando los números de identificación de cada equipo a mano y guardando listas locales en cada ordenador. Si dos equipos coinciden en número, se bloquean; además, cualquier virus en recepción puede alcanzar directamente los historiales médicos. El uso de 45 equipos obsoletos con Windows 7, dos servidores antiguos sin piezas de respaldo, el acceso desde casa con contraseñas simples y el envío de fichas de pacientes y facturas por memorias USB o correo electrónico generan duplicidades y exponen a Rehabia a pérdidas de información y sanciones graves de protección de datos (RGPD).
- **Solución implementada:** NeuTroN divide la red en carriles independientes y aislados por función (Consultas, Recepción, Administración, Equipos Terapéuticos e Invitados) con configuración automática para erradicar los fallos manuales. Se sustituyen los servidores antiguos por equipamiento empresarial con discos redundantes y baterías de respaldo eléctrico, se cierra el acceso abierto desde Internet instalando un túnel privado seguro (VPN) con doble verificación, y se unifica toda la información en un servidor central de carpetas por departamento y una base de datos única de pacientes, citas y facturas protegida con copias de seguridad automáticas e inborrables.
## Matriz de Traducción de Consultoría

**Síntoma expresado por el Diagnóstico Técnico Solución de Ingeniería** **Cliente (Rehabia) (NeuTroN) Propuesta**

|"Todo conectado en la misma red, como un enchufe grande"|Red plana (Flat LAN) en un único dominio de broadcast; nulo aislamiento entre departamentos.|Segmentación lógica mediante VLANs (802.1Q) por función y filtrado Inter-VLAN mediante Firewall.|
|---|---|---|
|"Cada máquina tiene numerito escrito a mano, si se repite se atascan"|Direccionamiento IPv4 estático manual sin gestión centralizada; colisiones de dirección IP.|Servidor DHCP centralizado con ámbitos por VLAN y reservas MAC para impresoras y servidores.|
|"Lista de nombres en archivo de cada PC, se pierde fácil"|Resolución de nombres local mediante ficheros hosts descentralizados e inmanejables.|Servidor DNS interno autoritativo integrado con Active Directory (rehabia.internal).|
|"Cajas servidor del sobrino hace años" (2 servidores de 8-12 años)|Hardware sin soporte ni redundancia física (Punto Único de Fallo-SPOF).|Migración a 3 servidores Rack empresariales con discos en RAID, protección SAI y virtualización.|
|"Abrir pantallita directa al servidor desde casa con clave simple"|Puerto RDP (3389/TCP) expuesto a Internet con credenciales débiles; riesgo crítico de ransomware y brecha RGPD.|Clausura de RDP en WAN, despliegue de VPN cifrada con MFA y políticas de contraseñas robustas.|
|"Carpetas en PCs, copiar por email o USB, duplicados en clientes y facturas"|Silos locales de información, pérdida de integridad referencial y falta de trazabilidad sobre datos médicos.|Servidor de Ficheros SMBv3 con permisos RBAC/NTFS y SGBD relacional normalizado en 3FN.|

# 1. Objetivos

## 1.1. Objetivos Estratégicos de Negocio

### 1.1.1. Escalabilidad y Expansión

Diseñar una infraestructura homogénea y modular que garantice la rápida incorporación de nuevas sedes sin alterar la operativa existente en Bilbao, Barakaldo, Getxo y Durango.

### 1.1.2. Cumplimiento Estricto del RGPD para Datos Médicos

Garantizar el máximo nivel de confidencialidad, trazabilidad e integridad en el tratamiento de historiales clínicos y datos de salud de categoría especial.

### 1.1.3. Teletrabajo y Movilidad Segura

Facilitar el acceso remoto seguro para el personal médico itinerante y la dirección, manteniendo la segregación y el control sobre los activos corporativos.

### 1.1.4. Resiliencia Operativa

Minimizar el impacto de fallos de infraestructura o incidentes de seguridad mediante tolerancias a fallos y alta disponibilidad operacional.

## 1.2. Objetivos Técnicos de Arquitectura

### 1.2.1. Segmentación Avanzada por VLAN

Implementar la segregación lógica de red entre voz IP, maquinaria terapéutica, equipos de consulta médica, recepción, gestión administrativa y red de invitados.

### 1.2.2. Centralización de Servicios IAM y Active Directory

Desplegar un control centralizado de identidades con políticas GPO homogéneas, autenticación multifactor y control de acceso basado en roles (RBAC).

### 1.2.3. Normalización e Integridad del SGBD

Modelar e implementar una base de datos relacional optimizada en Tercera Forma Normal (3FN) con restricciones estrictas de integridad referencial y mínimos privilegios.

### 1.2.4. Redundancia e Inmutabilidad de Backups

Asegurar la copia de seguridad inmutable y la recuperación técnica frente a ransomware siguiendo la estrategia 3-2-1 con almacenamiento redundante.

# 2. Planificación de desarrollo

El proyecto comienza auditando la infraestructura inicial para la creación del diseño de la red, definiendo la topología, el direccionamiento IP, los servicios principales y las conexiones remotas seguras (VPN). A partir de esto, se selecciona el hardware y los servidores adecuados según los perfiles de usuario (presencial o teletrabajo), garantizando su eficiencia y protección eléctrica.

Posteriormente, se implementa la gestión centralizada de identidades (como Active Directory) y se configuran los accesos y la seguridad mediante Políticas de Grupo (GPO), junto con el almacenamiento compartido y la monitorización de sistemas. Para la gestión de la información, se diseña una base de datos relacional normalizada, asegurando el control de accesos por roles y su correcto mantenimiento.

Por último, todo el entorno se protege asegurando la continuidad del negocio y el cumplimiento del RGPD. Esto se logra mediante un análisis de riesgos, copias de seguridad (estrategia 3-2-1 con RAID), planes de recuperación ante desastres y políticas estrictas de trazabilidad y borrado de datos.

## 2.1. Arquitectura Secuencial de Ejecución (Pirámide de Despliegue)

Para evitar interrupciones en la actividad asistencial de las cuatro clínicas de Rehabia, la implantación se divide en seis niveles secuenciales regidos por dependencias técnicas:

|Nivel|Fase Arquitectónica|Acciones Técnicas Exactas|Justificación de Dependencia|
|---|---|---|---|
|Nivel 0 (Cimientos)|Auditoría, Inventario y Análisis de Riesgos|Inventario de los 150 puestos, 12 impresoras, 2 servidores heredados|Sin conocer los activos físicos ni los datos sensibles tratados, es|

|||y 18 móviles. Identificación de SPOFs y clasificación RGPD.|inviable dimensionar las VLANs, permisos o el esquema del SGBD.|
|---|---|---|---|
|Nivel 1 (Base Física y Red)|Red, Segmentación y Sistemas Base|Diseño de topología multi-sede, segmentación en VLANs, plan IP (VLSM), despliegue de SO de servidores, DHCP y DNS interno.|Elimina las colisiones de IPs manuales y los ficheros hosts, creando la plataforma de transporte sobre la que operarán los demás servicios.|
|Nivel 2 (Núcleo IAM)|Identidad Centralizada y Acceso Remoto|Despliegue de OpenLDAP, estructura de OUs, grupos de seguridad, directivas centralizadas, separación de cuentas admin y túneles VPN (cerrando RDP directo).|Antes de crear carpetas compartidas o bases de datos, deben existir las identidades, los grupos departamentales y el túnel seguro de entrada.|
|Nivel 3 (Datos)|Centralización de Datos (SGBD y Ficheros)|Implementación del SGBD relacional normalizado en 3FN y Servidor de Ficheros SMBv3 con cuotas y permisos NTFS por rol.|Con la red estable y los usuarios autenticados, se migra la información desde USBs y PCs locales a repositorios centralizados e íntegros.|
|Nivel 4 (Resiliencia)|Continuidad, Backups y Monitorización|Copias de seguridad 3-2-1 inmutables (RTO < 4h, RPO < 1h), monitorización activa (Zabbix/Wazuh) y plan de actualizaciones.|Una vez centralizado el dato clínico, se blinda su disponibilidad, se automatiza su respaldo y se audita quién accede a él.|
|Nivel 5 (Cúspide)|Gobernanza, Cumplimiento y Escalabilidad|Políticas escritas (uso aceptable, MDM/BYOD, retención y borrado RGPD), respuesta ante incidentes y Roadmap a 6-12-24 meses.|Alinea la tecnología desplegada con la operativa humana, el cumplimiento legal y el crecimiento futuro a nuevas clínicas.|

## 2.2. Matriz de Asignación de Responsabilidades del Equipo Consultor

Con el fin de garantizar la trazabilidad individual en el diseño, configuración y validación técnica del proyecto, el equipo de NeuTroN divide sus responsabilidades en tres áreas de especialización:

- **Consultor 1 (Especialista en Redes y Seguridad Perimetral):** Diseño de topología física y lógica multi-sede, direccionamiento VLSM, configuración de VLANs (802.1Q), enrutamiento Inter-VLAN, listas de control de acceso (ACLs) en Firewall, servicios DHCP/DNS y túneles VPN Site-to-Site y Roadwarrior.
- **Consultor 2 (Especialista en Sistemas Operativos, Hardware e IAM):** Auditoría de inventario hardware, dimensionamiento de servidores Rack, matrices RAID y protección SAI, despliegue de Active Directory (OUs, usuarios, grupos AGDLP y GPOs), servidor de ficheros SMBv3 con permisos NTFS, MDM y monitorización Zabbix/Wazuh.
- **Consultor 3 (Especialista en Base de Datos SGBD, Respaldos y RGPD):** Diseño del modelo Entidad-Relación y normalización en 3FN del SGBD de Rehabia, implementación DDL/DML, creación de roles de mínimo privilegio en el motor,

automatización de backups 3-2-1, simulacros de restauración y cumplimiento normativo

- RGPD.
# 3. Planificación de Pruebas y Validación

## 3.1. Criterios de Aceptación y Parámetros de Auditoría

- **Objetivos de Recuperación (RTO y RPO):** Definición explícita de un RTO máximo de 4 horas para servicios críticos de SGBD/ficheros y un RPO menor a 1 hora en la pérdida de transacciones médicas.
- **Políticas de Aislamiento por VLAN:** Bloqueo total de tráfico inter-VLAN no autorizado mediante listas de control de acceso (ACLs) y verificación de aislamiento de la red médica.
- **Principio de Mínimo Privilegio:** Auditoría del modelo RBAC garantizando que los perfiles operativos solo accedan a los recursos estrictamente indispensables para su función.
## 3.2. Batería de Pruebas, Simulacros y Evidencias de Restauración

- **Prueba 1-Aislamiento de Red y Reglas de Firewalleado:** Validación mediante escaneo de puertos (Nmap) desde VLAN de invitados comprobando la imposibilidad de alcanzar interfaces de gestión o VLANs médicas.
- **Prueba 2-Auditoría de Acceso Remoto VPN e IAM:** Intentos de acceso VPN simulados sin autenticación multifactor (MFA) o desde usuarios no autorizados, verificando la denegación de acceso y la generación inmediata de logs de auditoría.
- **Prueba 3-Mínimo Privilegio en Sistemas de Ficheros:** Comprobación mediante usuarios de prueba de recepción intentando acceder a la carpeta compartida de Dirección, verificando la denegación por ACLs gestionadas mediante OpenLDAP.
- **Prueba 4 - Integridad y Transaccionalidad del SGBD:** Inyección de datos erróneos o violaciones de claves foráneas para certificar el rollback automático y la consistencia del modelo relacional.
- **Prueba 5 - Simulacro de Disaster Recovery (RAID 5 y Restauración):** Extracción física de un disco en el arreglo RAID 5 y restauración posterior de un volumen completo desde la copia inmutable en el repositorio de respaldo dentro del RTO establecido de 4 horas.
# 4. Desarrollo Técnico

## 4.1. Auditoría e Inventario de la Infraestructura Inicial

### 4.1.1. Purga del Hardware Heredado

- **Erradicación de Windows 7 (Riesgo Crítico):** Los 45 equipos con Windows 7 (30 PCs de sobremesa y 15 portátiles) se retiran inmediatamente y se envían a reciclaje

certificado. Son un vector de entrada directo para el ransomware al llevar años sin

- parches de seguridad. Sus discos duros deben ser formateados a bajo nivel o destruidos físicamente para evitar fugas de historiales clínicos.
- **Evaluación de Windows 10:** Los 80 equipos con Windows 10 (55 sobremesa y 25 portátiles, de 4-6 años) se auditan con urgencia. Solo se conservarán aquellos con procesadores de 8ª generación (o equivalente) y chip TPM 2.0 que soportan la actualización a Windows 11. A estos equipos se les instalará un SSD y se ampliará la RAM a 16 GB si es necesario para estirar su vida útil 3 años más. Los equipos restantes que no soporten Windows 11 causarán baja definitiva en el inventario, aplicándose un borrado seguro certificado (NIST SP 800-88) antes de su entrega a un gestor autorizado de residuos RAEE.
- **Servidores Heredados:** Las dos máquinas de 8-12 años se apagan en el momento en que la nueva infraestructura esté operativa. No se reutilizan ni para copias de seguridad locales. Su fiabilidad mecánica es nula.
- **Impresoras y Memoria NVRAM:** Las 12 impresoras multifunción (de entre 5 y 12 años de antigüedad) almacenan documentos en sus discos duros o memorias internas. Antes de darlas de baja o reubicarlas, se debe realizar un borrado criptográfico de la memoria interna. En una clínica, una impresora antigua que se retira sin sanitizar constituye una fuga de datos médicos masiva.
### 4.1.2. Propuesta de Adquisición y Reasignación

- **Atención Clínica (105 puestos):** Sustituir los equipos obsoletos por Mini PCs (Small Form Factor) anclados detrás de los monitores. Requieren procesadores eficientes (ej. Intel Core i3/i5 de 13ª Gen), 16 GB de RAM y almacenamiento NVMe. Deben ser terminales de acceso rápido y limpio al SGBD, sin almacenamiento local de datos de pacientes.
- **Coordinación, Dirección y Recepción (45 puestos):** Los 25 equipos que ya soportan Windows 11 se reasignan a recepción y administración pura. Para los perfiles de dirección y médicos itinerantes (teletrabajo o rotación entre Bilbao, Barakaldo, Getxo y Durango), se adquieren portátiles corporativos nuevos con cifrado BitLocker obligatorio en el disco.
- **Impresión Segura (Pull Printing):** Renovación a equipos multifunción centralizados. Se bloquea la impresión directa. El empleado envía el trabajo al servidor y solo se imprime cuando el usuario pasa su tarjeta o introduce un PIN en la máquina física. Esto evita que los historiales médicos se queden abandonados en la bandeja de salida.
- **Servidores (Infraestructura Local):** Adquisición de tres servidores Rack empresariales (ej. Dell PowerEdge o HPE ProLiant) montados en un armario securizado. Uno para el Controlador de Dominio (identidad), otro para virtualizar el SGBD/Ficheros y un tercero aislado físicamente con discos masivos en RAID 5 para el repositorio de copias de seguridad inmutables.
- **Gestión de Dispositivos (MDM):** Implementación de una política estricta. Los 18 móviles corporativos se inscriben en una plataforma de gestión (tipo Microsoft Intune). Si un médico usa su móvil personal (BYOD), se instala un perfil de trabajo que aísla los datos corporativos, impidiendo copiar texto de la aplicación de la clínica a aplicaciones de mensajería externas, con capacidad de borrado remoto en caso de pérdida.

### 4.1.3. Consolidación del Inventario Inicial Auditado

|Dispositivo|Cantidad Auditada|Estado y Sistemas Operativos|Acción Técnica Planificada|
|---|---|---|---|
|PCs de sobremesa|105 uds.|55 Win 10; 30 Win 7; 20 Win 11 (4-10 años)|Retirada inmediata de los 30 Win 7; actualización a Win 11 Pro + SSD/16GB RAM en equipos compatibles.|
|Portátiles|45 uds.|25 Win 10; 15 Win 7; 5 Win 11 (3-9 años)|Retirada de los 15 Win 7; compra de 15 portátiles nuevos; imposición de BitLocker y VPN en los 45 equipos.|
|Impresoras multifunción|12 uds.|Antigüedad de 5 a 12 años; modelos compartidos|Borrado criptográfico de memoria NVRAM y despliegue de impresión retenida (Pull Printing).|
|Servidores físicos|2 uds.|Antigüedad de 8 a 12 años; sin soporte ni RAID|Apagado definitivo y migración a 3 servidores Rack empresariales en el CPD de Bilbao.|
|Móviles corporativos|18 uds.|Asignados a dirección y personal itinerante|Inventario de versión iOS/Android e inscripción obligatoria en plataforma MDM (Intune).|
|Equipos terapéuticos|En recuento|Maquinaria clínica y de diagnóstico|Aislamiento estricto en VLAN 70 exclusiva con bloqueo de salida a Internet y red administrativa.|

## 4.2. Diseño de Red y Comunicaciones

### 4.2.1. Topología Física y Lógica

Para dar cobertura a los 150 empleados repartidos entre las cuatro clínicas de Rehabia sin interrumpir el servicio, se establece una distribución parametrizada con sede central en Bilbao (75 puestos: 55 Atención Clínica, 9 Recepción, 7 Administración y 4 Dirección, albergando el CPD central) y sedes periféricas en Barakaldo (30 puestos: 19 Clínica, 4 Recepción, 3 Administración y 4 Dirección), Getxo (25 puestos: 17 Clínica, 4 Recepción, 3 Administración y 1 Dirección) y Durango (20 puestos: 14 Clínica, 3 Recepción, 2 Administración y 1 Dirección).

Físicamente se despliega una topología en estrella jerárquica en cada centro compuesta por un Firewall perimetral de nueva generación y Switches gestionables de capa 2/3 con soporte IEEE 802.1Q y PoE+, interconectados mediante túneles VPN IPsec Site-to-Site en estructura Hub-and-Spoke (actuando Bilbao como concentrador central).

Lógicamente se elimina la red plana segmentando el tráfico en 8 VLANs funcionales para aislar dominios de difusión, aplicar políticas de seguridad mediante cortafuegos inter-VLAN y garantizar la calidad de servicio (QoS) adecuada a cada tipo de tráfico:

- **VLAN 10 (MGMT):** Gestión de switches, puntos de acceso e interfaces fuera de banda (iDRAC/iLO).
- **VLAN 20 (SERVERS):** Exclusiva en el CPD de Bilbao para Controladores de Dominio, SGBD, Servidor de Ficheros y Backups.
- **VLAN 30 (DIRECCION):** Equipos de coordinación médica y dirección.
- **VLAN 40 (ADMIN):** Equipos de administración, facturación y recursos humanos.
- **VLAN 50 (RECEPCION):** Mostradores de atención al paciente, citas e impresoras multifunción.
- **VLAN 60 (CLINICA):** Los 105 terminales de consulta de fisioterapia y rehabilitación.
- **VLAN 70 (IOT_MED):** Maquinaria terapéutica conectada y teléfonos VoIP, aislada del resto de departamentos.
- **VLAN 99 (GUEST):** Red Wi-Fi para pacientes en sala de espera con acceso exclusivo a Internet.
### 4.2.2. Plan de Direccionamiento IP (VLSM / CIDR)

Para garantizar una escalabilidad limpia hacia futuras clínicas sin solapamientos de rutas, se asigna un bloque /16 privado por sede: Bilbao (10.10.0.0/16), Barakaldo (10.20.0.0/16), Getxo (10.30.0.0/16), Durango (10.40.0.0/16) y reserva para una quinta sede (10.50.0.0/16). Dentro de cada sede se aplica subnetting VLSM ajustado al volumen real de hosts:

|VLAN ID|Segment o|Subred / CIDR|Máscara|Gateway|Rango de Hosts Útiles|Hosts Máx.|Asignació n|
|---|---|---|---|---|---|---|---|
|VLAN 60|Atención Clínica|10.10.0.0/2 5|255.255.25 5.128|10.10.0.1|10.10.0.2 - 10.10.0.12 6|126|DHCP|
|VLAN 99|Invitados Wi-Fi|10.10.0.12 8/25|255.255.25 5.128|10.10.0.12 9|10.10.0.13 0 - 10.10.0.25 4|126|DHCP (Lease 2h)|

|VLAN 70|Terapéutic os / VoIP|10.10.1.0/2 6|255.255.25 5.192|10.10.1.1|10.10.1.2 - 10.10.1.62|62|Reserva DHCP|
|---|---|---|---|---|---|---|---|
|VLAN 50|Recepción e Impr.|10.10.1.64/ 27|255.255.25 5.224|10.10.1.65|10.10.1.66 - 10.10.1.94|30|DHCP + Reserva MAC|
|VLAN 40|Administra ción|10.10.1.96/ 27|255.255.25 5.224|10.10.1.97|10.10.1.98 - 10.10.1.12 6|30|DHCP|
|VLAN 30|Dirección|10.10.1.12 8/28|255.255.25 5.240|10.10.1.12 9|10.10.1.13 0 - 10.10.1.14 2|14|DHCP|
|VLAN 10|Gestión IT (MGMT)|10.10.1.14 4/28|255.255.25 5.240|10.10.1.14 5|10.10.1.14 6 - 10.10.1.15 8|14|IP Estática|
|VLAN 20|Servidores CPD|10.10.1.16 0/28|255.255.25 5.240|10.10.1.16 1|10.10.1.16 2 - 10.10.1.17 4|14|IP Estática|
|VPN-RW|Teletrabajo VPN|10.10.250. 0/26|255.255.25 5.192|10.10.250. 1|10.10.250. 2 - 10.10.250. 62|62|Pool VPN|

En las sedes de Barakaldo (10.20.X.X), Getxo (10.30.X.X) y Durango (10.40.X.X) se replica idéntica estructura en el tercer y cuarto octeto para estandarizar el mantenimiento de listas de control de acceso.

### 4.2.3. Servicios de Red Centralizados (DHCP y DNS)

- **Servicio DHCP y Prevención de Duplicidades:** Se configura el servicio DHCP en el servidor de servicios primario (SRV-DHCP01, 10.10.1.162) con agentes DHCP Relay (ip helper-address) en las interfaces de puerta de enlace de cada VLAN y sede. Se excluyen las primeras 10 direcciones de cada subred para equipamiento de red, se crean reservas estáticas por dirección MAC para las 12 impresoras multifunción y se habilita DHCP Snooping junto con detección de conflictos mediante ping previo a la concesión para erradicar las colisiones de IP.
- **Servicio DNS Interno Autoritativo:** Se vacían los ficheros hosts locales de los 150 equipos mediante políticas centralizadas. Los servidores DNS primario y secundario operan como servidores DNS internos autoritativos para la zona privada rehabia.internal con actualizaciones dinámicas seguras integradas en OpenLDAP y reenviadores externos cifrados mediante DNS-over-TLS (1.1.1.2 y 9.9.9.9).
### 4.2.4. Conectividad Inter-sedes y Acceso Remoto Seguro (VPN)

- **Túneles VPN Site-to-Site:** Interconexión permanente entre Barakaldo, Getxo y Durango hacia el CPD de Bilbao mediante túneles IPsec IKEv2 (cifrado AES-256-GCM, integridad SHA-384, Diffie-Hellman Grupo 20).
- **Teletrabajo Seguro (Roadwarrior) y Cierre de RDP:** Se clausura de inmediato el puerto TCP 3389 (RDP) expuesto en el router de frontera. Los usuarios de dirección y médicos itinerantes se conectan mediante un concentrador VPN WireGuard / OpenVPN integrado con OpenLDAP vía RADIUS y Autenticación Multifactor (MFA) obligatoria.

- **Filtrado Inter-VLAN y Seguridad Perimetral:** El Firewall aplica una política por defecto de denegación (Default Deny) entre segmentos: la VLAN 60 (Clínica) solo puede alcanzar el puerto del SGBD y la compartición clínica SMB en la VLAN 20; la VLAN 40 (Administración) accede al SGBD y a las comparticiones SMB de Administración y Facturación; la VLAN 50 (Recepción) solo accede a los servicios de agenda, admisión e impresión; la VLAN 70 (Equipos Terapéuticos) tiene bloqueada toda salida a Internet; y la VLAN 99 (Invitados) tiene prohibido el enrutamiento hacia cualquier red privada RFC
1918.
## 4.3. Propuesta de Hardware y Equipamiento

### 4.3.1. Análisis de Perfiles de Usuario (Presencial vs. Teletrabajo)

- **Perfil Clínico Presencial (105 usuarios en puestos compartidos):** Fisioterapeutas que operan en boxes y salas de rehabilitación en turnos rotativos (55 en Bilbao, 19 en Barakaldo, 17 en Getxo y 14 en Durango). Requieren inicio de sesión rápido y consulta ágil del SGBD sin almacenar ficheros clínicos en el disco local.
- **Perfil de Recepción y Administración Presencial (35 usuarios):** Empleados fijos en mostrador y oficinas (20 en Recepción: 9 Bilbao, 4 Barakaldo, 4 Getxo, 3 Durango; y 15 en Administración: 7 Bilbao, 3 Barakaldo, 3 Getxo, 2 Durango) con uso intensivo de aplicaciones de citas, facturación, ofimática y escaneo de documentos.
- **Perfil Híbrido e Itinerante (10 usuarios de dirección y coordinación):** Directivos y coordinadores (4 en Bilbao, 4 en Barakaldo, 1 en Getxo y 1 en Durango) que rotan entre sedes o realizan teletrabajo, necesitando portátiles corporativos con cifrado completo de disco y conexión VPN.
### 4.3.2. Equipos de Usuario y Estaciones de Trabajo

- **Estaciones de Consulta Clínica:** Adquisición de Mini PCs empresariales formato Micro/SFF (procesador Intel Core i5 de 13ª Gen, 16 GB RAM, 256 GB SSD NVMe, chip TPM 2.0 y Windows 11 Pro) instalados mediante soporte VESA tras los monitores para sustituir los 30 PCs con Windows 7 y aquellos equipos Windows 10 no actualizables.
- **Puestos de Recepción y Administración:** Reasignación de los 20 PCs de sobremesa con Windows 11 y actualización a Windows 11 Pro de los equipos Windows 10 compatibles (CPU de 8ª Gen o superior con TPM 2.0), ampliando su memoria a 16 GB RAM e instalando unidades SSD.
- **Parque Portátil (45 unidades):** Retirada de los 15 portátiles con Windows 7 y compra de 15 portátiles empresariales nuevos (16 GB RAM, 512 GB NVMe, TPM 2.0, Windows 11 Pro) que, sumados a los 5 portátiles actuales con Windows 11 y los 25 actualizados desde Windows 10, completan las 45 unidades protegidas con BitLocker.
### 4.3.3. Infraestructura de Servidores (Bare Metal / Rack)

En el CPD de la sede central de Bilbao se despliega un armario Rack de 24U con cerradura y ventilación forzada que aloja tres servidores empresariales con fuentes de alimentación redundantes:

- **Servidor 1 - SRV-HV01 (Identidad y Servicios de Red):** Hipervisor con 2 discos SSD Enterprise en RAID 1 (Espejo) que ejecuta el Servidor OpenLDAP Principal

(SRV-LDAP01: OpenLDAP, DNS, DHCP, RADIUS) y el servidor de Monitorización y

- Logs (SRV-MON01).
- **Servidor 2 - SRV-HV02 (Datos Clínicos, Ficheros y Redundancia IAM):** Servidor con 64 GB RAM ECC, 2 SSD en RAID 1 para el hipervisor y 4 discos NVMe Enterprise en RAID 10 para alojar el servidor de Base de Datos (SRV-DB01), el Servidor de Ficheros e Impresión (SRV-FS01) y el Controlador de Dominio Secundario (SRV-DC02).
- **Servidor 3 - SRV-BKP01 (Repositorio Físico de Backups Inmutables):** Servidor físico aislado del entorno OpenLDAP, equipado con 4 discos HDD Enterprise de 8 TB en RAID 5 (24 TB útiles con tolerancia al fallo de un disco físico) dedicado exclusivamente al repositorio de copias de seguridad inmutables.
### 4.3.4. Protección Eléctrica (SAI) y Eficiencia Energética

- **Protección en CPD Central (Bilbao):** Instalación de un SAI (UPS) Online de Doble Conversión en formato Rack de 3000 VA / 2700 W conectado a los tres servidores y al núcleo de red. Ante un corte eléctrico superior a 10 minutos, el agente de red inicia el apagado ordenado (Graceful Shutdown) de las máquinas virtuales y del SGBD para evitar corrupciones en las tablas.
- **Protección en Sedes Periféricas (Barakaldo, Getxo y Durango):** Despliegue de un SAI Line-Interactive de 1000 VA en cada armario de comunicaciones periférico para mantener activos el router de fibra, el firewall VPN y el switch PoE+.
### 4.3.5. Virtualización Ligera sobre Raspberry Pi 5

Como arquitectura de respaldo, alta disponibilidad y entornos aislados para microservicios de soporte en las sedes periféricas y la sede central, se despliega una infraestructura de virtualización basada en contenedores (Docker / Podman) sobre clusters de Raspberry Pi 4 (4 GB RAM, almacenamiento NVMe sobre HAT PCIe). Esta solución proporciona una alta eficiencia energética con consumo mínimo y respuesta inmediata ante contingencias. La distribución exacta comprende los 13 contenedores operativos de la infraestructura:

- **1. srv-fw01-ngfw:** Cortafuegos perimetral NGFW e inspección de tráfico (VLAN 10, IP:
10.10.1.1, Puertos: 80/443/UDP 1194/51820). Firewall, enrutamiento Inter-VLAN y concentrador VPN.
- **2. srv-dc01-dns:** Servidor DNS autoritativo interno para la zona rehabia.internal (VLAN 20, IP: 10.10.1.162, Puerto: UDP/TCP 53). Resolución de nombres interna y reenviadores cifrados DoT.
- **3. srv-dc01-dhcp:** Servidor DHCP centralizado con DHCP Relay por subred (VLAN 20, IP: 10.10.1.162, Puerto: UDP 67). Asignación dinámica de IPs y reservas estáticas MAC.
- **4. srv-dc01-ldap:** Directorio centralizado OpenLDAP con overlay ppolicy (VLAN 20, IP:
10.10.1.162, Puertos: TCP 389/636). Autenticación de identidades y gestión de cuentas nominales.
- **5. srv-db01-sgbd:** Motor de base de datos relacional PostgreSQL / MariaDB (VLAN 20, IP: 10.10.1.165, Puerto: TCP 5432/3306). Almacenamiento centralizado de historias clínicas, citas y facturación.
- **6. srv-db-adminer:** Herramienta ligera de administración web de base de datos para DBA (VLAN 20, IP: 10.10.1.165, Puerto: TCP 8080). Gestión y mantenimiento del SGBD por el rol DBA.

- **7. srv-fs01-smb:** Servidor de archivos SMBv3 con integración LDAP y ACLs (VLAN 20, IP: 10.10.1.166, Puerto: TCP 445). Repositorio centralizado de documentos y recursos compartidos DFS.
- **8. srv-bkp01:** Servidor y orquestador de copias de seguridad inmutables (VLAN 20, IP:
10.10.1.167, Puerto: TCP 22/8443). Ejecución de respaldos programados y archivado WAL.
- **9. srv-mon01-logs:** Sistema centralizado de monitorización y SIEM Wazuh/Zabbix (VLAN 20, IP: 10.10.1.168, Puertos: TCP 10050/1514/1515/5601). Recolección de logs, métricas y auditoría de eventos.
- **10. srv-vpn-gw:** Pasarela de acceso remoto seguro WireGuard/OpenVPN con MFA (VLAN-RW, Pool IP: 10.10.250.0/26, Puerto: UDP 51820). Acceso seguro para personal de teletrabajo e itinerante.
- **11. client-vlan50-recepcion:** Contenedor de simulación y pruebas para la subred de recepción (VLAN 50, Rango IP: 10.10.1.66-94). Validación de políticas GPO, reglas de firewall y acceso a citas.
- **12. client-vlan60-clinica:** Contenedor de simulación y pruebas para puestos de atención clínica (VLAN 60, Rango IP: 10.10.0.2-126). Validación de acceso restringido al SGBD e historiales médicos.
- **13. client-vlan99-guest:** Contenedor de simulación y aislamiento de la red de invitados Wi-Fi (VLAN 99, Rango IP: 10.10.0.130-254). Comprobación de aislamiento total hacia subredes corporativas.
## 4.4. Infraestructura de Sistemas e Identidades

### 4.4.1. Gestión Centralizada de Identidades (OpenLDAP)

Se implementa la infraestructura de directorio centralizado OpenLDAP para la gestión unificada de identidades en rehabia.internal, complementada con el módulo ppolicy (Password Policy Overlay) y replicación SyncRepl multimaestro/espejo entre SRV-LDAP01 y SRV-LDAP02. Se suprimen las cuentas genéricas: cada uno de los 150 empleados dispone de una cuenta nominal única. Se aplica una separación estricta de privilegios administrativos mediante cuentas específicas con prefijo adm_ para la gestión de sistemas, restringiendo el acceso administrativo directo a los equipos finales mediante un control de endpoint centralizado.

### 4.4.2. Estructuración de Unidades Organizativas (OUs), Usuarios y Grupos

Se diseña un árbol DIT (Directory Information Tree) estructurado por sedes (ou=Bilbao [75 usuarios/equipos], ou=Barakaldo [30 usuarios/equipos], ou=Getxo [25 usuarios/equipos], ou=Durango [20 usuarios/equipos]), subdividido en ou=Usuarios y ou=Equipos por departamento (Clinica, Recepcion, Administracion, Direccion), junto con ou=Servidores, ou=Grupos_Seguridad y ou=Cuentas_Admin.

La asignación de permisos y pertenencia a grupos utiliza clases de objeto posixGroup / groupOfNames para estructurar los roles globales (posixGroup: fisios, recepcion, administracion, direccion) y controlar los accesos compartidos en servicios SMB y el SGBD mediante ACLs y mapeo de identidades LDAP.

### 4.4.3. Políticas Directivas: Seguridad, Accesos y Ahorro Energético

### 4.4.3. Políticas Directivas: Seguridad, Accesos y Ahorro Energético

- **Policy_Password_Lockout:** Configuración del overlay ppolicy en OpenLDAP con longitud mínima de 12 caracteres, requisitos de complejidad, historial de 12 contraseñas (pwdInHistory), vigencia máxima de 90 días (pwdMaxAge) y bloqueo automático de cuenta (pwdMaxFailure) durante 30 minutos tras 5 intentos fallidos.
- **Policy_Disable_USB:** Denegación de lectura y escritura en puertos de almacenamiento masivo mediante agente de gestión de endpoints centralizado en todas las estaciones de Atención Clínica, Recepción y Administración para impedir la extracción de historiales y facturas.
- **Policy_ScreenLock:** Bloqueo automático de sesión tras 5 minutos de inactividad con requerimiento de contraseña de usuario para proteger la privacidad de los pacientes en consulta.
- **Policy_DiskEncryption:** Cifrado obligatorio de disco XTS-AES 256 en los 45 portátiles corporativos con custodia centralizada de claves de recuperación.
- **Policy_PowerSave:** Apagado de pantalla a los 10 minutos de inactividad y apagado automático programado de los equipos de sobremesa a las 22:00 h mediante gestión de políticas de endpoint.
### 4.4.4. Almacenamiento Centralizado y Permisos de Carpetas Compartidas

En el servidor SRV-FS01 se despliega un Servidor de Ficheros SMBv3 con cifrado en tránsito obligatorio, autenticación PAM/LDAP centralizada y listas de control de acceso (ACLs) POSIX/NTFS para que cada trabajador visualice únicamente las carpetas a las que tiene derecho de acceso:

|Ruta Compartida (DFS)|GG_Direccion|GG_Administ racion|GG_Recepcio n|GG_Fisios|Cuota y Filtro FSRM|
|---|---|---|---|---|---|
|\\rehabia.intern al\dfs\Direccion|Modificar (RW)|Denegado|Denegado|Denegado|50 GB | Bloqueo ejecutables|
|\\rehabia.intern al\dfs\Administr acion|Lectura (R)|Modificar (RW)|Denegado|Denegado|100 GB | Facturas y nóminas|
|\\rehabia.intern al\dfs\Recepcio n_Citas|Lectura (R)|Lectura (R)|Modificar (RW)|Lectura (R)|50 GB | Consentimiento s RGPD|
|\\rehabia.intern al\dfs\Documen tacion_Clinica|Lectura (R)|Denegado|Denegado|Modificar (RW)|250 GB | Protocolos clínicos|
|\\rehabia.intern al\dfs\Comun_ Plantillas|Modificar (RW)|Lectura (R)|Lectura (R)|Lectura (R)|20 GB | Plantillas corporativas|

### 4.4.5. Monitorización Proactiva de Servidores y Servicios

- **Monitorización de Infraestructura (Zabbix + Grafana):** Despliegue de agentes Zabbix y paneles Grafana para supervisar uso de CPU, memoria RAM, estado SMART y salud

de los arreglos RAID 1/10/5, latencia de los túneles VPN inter-sedes y carga de los SAIs

- vía SNMPv3, con alertas inmediatas al equipo técnico.
- **Centralización de Logs y Auditoría (Wazuh SIEM):** Recolección centralizada de logs de seguridad de los servidores (inicios de sesión, cuentas bloqueadas, acceso a carpetas clínicas) y auditoría de consultas sobre el SGBD.
## 4.5. Administración de Base de Datos (SGBD)

### 4.5.1. Modelo Relacional y Normalización de Datos

Con el objetivo de erradicar las listas duplicadas de clientes y facturas y unificar la operativa de Bilbao, Barakaldo, Getxo y Durango, se diseña e implementa la base de datos relacional centralizada rehabia_db en el servidor SRV-DB01, dividida en 6 módulos lógicos y 16 tablas normalizadas en Tercera Forma Normal (3FN):

MÓDULO 1: ESTRUCTURA CORPORATIVA, PERSONAL Y PACIENTES

sedes

- id_sede (PK, INT) nombre_sede (UQ, VARCHAR(50)) direccion (VARCHAR(150)) telefono (VARCHAR(20)
salas

- id_sala (PK, INT) id_sede (FK, INT) nombre_sala (VARCHAR(50)) equipamiento_sala (TEXT)
empleados

- id_empleado (PK, INT) id_sede_base (FK, INT) dni (UQ, VARCHAR(15)) nombre_apellidos (VARCHAR(120)) rol_departamento (ENUM) especialidad (VARCHAR(80))

num_colegiado (UQ, VARCHAR(30))

- telefono (VARCHAR(20)) activo (BOOLEAN)
pacientes

- id_paciente (PK, INT) dni (UQ, VARCHAR(15)) nombre_apellidos (VARCHAR(120)) fecha_nacimiento (DATE) direccion (VARCHAR(150)) numero_emergencia (VARCHAR(20)) fecha_ingreso (DATE) fecha_alta (DATE)
MÓDULO 2: AGENDA Y CITAS citas

- id_cita (PK, INT) id_paciente (FK, INT) id_fisioterapeuta (FK, INT) id_sala (FK, INT) fecha_hora (UQ, TIMESTAMP) tipo_cita (VARCHAR(50)) estado_cita (ENUM)
MÓDULO 3: HISTORIAL CLÍNICO Y EVALUACIÓN (DATOS SENSIBLES RGPD) ❖ historial_clinico

- ➢ id_historial (PK, INT) ➢ id_paciente (FK, UQ, INT) ➢ antecedentes_medicos (TEXT)

➢ alergias_contraindicaciones (TEXT)

- ❖ evaluaciones_clinicas ➢ id_evaluacion (PK, INT) ➢ id_historial (FK, INT) ➢ id_cita (FK, INT) ➢ motivo_consulta (TEXT) ➢ diagnostico_fisioterapeutico (TEXT)
MÓDULO 4: PLANES DE TRATAMIENTO, EVOLUCIÓN Y EJERCICIOS planes_tratamiento

- id_plan (PK, INT) id_paciente (FK, INT) id_fisioterapeuta (FK, INT) fecha_inicio (DATE) fecha_fin_estimada (DATE) objetivo_general (TEXT)
pautas_ejercicios

- id_pauta (PK, INT) id_plan (FK, INT) id_ejercicio (FK, INT) series (INT) repeticiones (INT)
ejercicios

- id_ejercicio (PK, INT) nombre (VARCHAR(100)) zona_corporal (VARCHAR(60)) instrucciones (TEXT)
sesiones_evolucion

- id_sesion (PK, INT)

id_plan (FK, INT)

- id_cita (FK, UQ, INT) tecnicas_aplicadas (TEXT)
MÓDULO 5: CATÁLOGO DE TRATAMIENTOS ❖ tratamientos

- ➢ id_tratamiento (PK, INT) ➢ nombre_tratamiento (UQ, VARCHAR(100)) ➢ precio (DECIMAL(8,2))
MÓDULO 6: FACTURACIÓN, BONOS Y COBROS ❖ bonos_paciente

- ➢ id_bono (PK, INT) ➢ id_paciente (FK, INT) ➢ id_tratamiento (FK, INT) ➢ sesiones_totales (INT) ➢ sesiones_restantes (INT) ➢ fecha_compra (DATE)
❖ facturas

- ➢ id_factura (PK, INT) ➢ id_paciente (FK, INT) ➢ numero_factura (UQ, VARCHAR(30)) ➢ fecha_emision (DATE) ➢ monto_total (DECIMAL(10,2)) ➢ estado (ENUM)
❖ lineas_factura

- ➢ id_linea (PK, INT) ➢ id_factura (FK, INT) ➢ id_tratamiento (FK, INT) ➢ id_bono (FK, INT) ➢ cantidad (INT) ➢ precio_unitario (DECIMAL(8,2))
❖ pagos

- ➢ id_pago (PK, INT) ➢ id_factura (FK, INT) ➢ fecha_pago (DATE) ➢ metodo_pago (ENUM)
Justificación de Normalización: El esquema cumple la Primera Forma Normal (1FN) al contener únicamente valores atómicos (desglosando las pautas de ejercicios y las líneas de factura en tablas independientes), la Segunda Forma Normal (2FN) al depender cada atributo no clave de la totalidad de la clave primaria, y la Tercera Forma Normal (3FN) al

eliminar dependencias transitivas (la sede de cada cita se determina unívocamente a través de la relación id_sala -> salas.id_sede, impidiendo asignar una sala de una clínica distinta). Los atributos de control operativo (sesiones_restantes y monto_total) se mantienen consistentes mediante disparadores (Triggers) transaccionales.

### 4.5.2. Implementación de Consultas e Integridad Referencial

- **Integridad Referencial y Semántica:** Todas las claves foráneas críticas incorporan la restricción ON DELETE RESTRICT y ON UPDATE CASCADE, impidiendo el borrado accidental de pacientes que posean historial médico o facturas emitidas. Se declaran restricciones UNIQUE sobre el DNI de pacientes y empleados, sobre numero_factura, y restricciones compuestas UNIQUE(id_fisioterapeuta, fecha_hora) y UNIQUE(id_sala, fecha_hora) en la tabla citas para impedir solapamientos en la agenda.
- **Optimización y Consultas de Negocio:** Se implementan índices B-Tree sobre pacientes(dni), citas(fecha_hora) y facturas(numero_factura, estado) para optimizar las consultas de agenda diaria por fisioterapeuta, evolución clínica del paciente y control de cobros pendientes.
### 4.5.3. Control de Accesos y Roles en el SGBD (Mínimo Privilegio)

De manera independiente a la seguridad de red y de Active Directory, el motor SGBD aplica control de acceso interno mediante cuatro roles específicos:

|Rol Interno SGBD|Tablas Autorizadas y Privilegios (GRANT)|Tablas Denegadas (REVOKE ALL)|Justificación RGPD y Negocio|
|---|---|---|---|
|rol_clinico (105 Fisios)|SELECT, INSERT, UPDATE en historial_clinico, evaluaciones_clinicas, planes_tratamiento, sesiones_evolucion, pautas_ejercicios. SELECT en pacientes, citas, salas.|facturas, lineas_factura, pagos|El personal clínico gestiona diagnósticos y tratamientos sin acceso a la facturación económica.|
|rol_recepcion (20 Recepción)|SELECT, INSERT, UPDATE en pacientes, citas, bonos_paciente. SELECT en salas y tratamientos.|historial_clinico, evaluaciones_clinicas, sesiones_evolucion|Recepción gestiona admisiones y citas pero tiene prohibido acceder a diagnósticos médicos (RGPD).|
|rol_administracion (15 Admin)|SELECT, INSERT, UPDATE en facturas, lineas_factura, pagos, tratamientos. SELECT en pacientes y bonos_paciente.|historial_clinico, evaluaciones_clinicas, sesiones_evolucion|Administración emite facturas y registra cobros sin visualizar patologías ni historiales clínicos.|
|rol_dba_backup (Mantenimiento)|Permisos de esquema (DDL) y lectura para copias de seguridad restringido a conexión local (localhost).|Bloqueado desde las VLANs de usuario|Rol técnico exclusivo para tareas programadas de respaldo y mantenimiento de índices.|

### 4.5.4. Mantenimiento y Respaldos de la Base de Datos

- **Respaldo Transaccional Continuo:** Archivado horario de registros de transacciones (WAL / Binlogs) hacia SRV-BKP01, garantizando una pérdida máxima de datos inferior a 1 hora (RPO < 1h) y capacidad de recuperación en un instante exacto (Point-in-Time Recovery).
- **Copia Completa Diaria:** Ejecución automatizada a la 01:00 h AM de un volcado lógico completo en caliente (pg_dump / mariadb-dump--single-transaction) comprimido y cifrado con AES-256.
- **Mantenimiento Preventivo del Motor:** Tarea programada todos los domingos a las 03:00 h AM que ejecuta VACUUM ANALYZE / OPTIMIZE TABLE para regenerar índices y actualizar las estadísticas del planificador de consultas.
## 4.6. Seguridad, Continuidad de Negocio y Cumplimiento Normativo (RGPD)

### 4.6.1. Análisis de Riesgos y Matriz de Controles

|ID|Activo Afectado|Amenaza / Vulnerabilida d|Riesgo Inicial|Control Técnico y Organizativo Implementad o|Riesgo Residual|
|---|---|---|---|---|---|
|R-01|SGBD e Historiales Clínicos|Ransomware vía RDP expuesto o equipos Windows 7 sin parches.|CRÍTICO|Clausura de RDP en WAN, VPN con MFA, retirada de los 45 Win 7, segmentación VLAN y backups inmutables.|Bajo|
|R-02|Servidores Físicos|Avería mecánica en los 2 servidores de 8-12 años (SPOF).|CRÍTICO|Sustitución por 3 servidores Rack con RAID 1/10/5, PSU redundante, SAI Online y doble controlador OpenLDAP.|Bajo|
|R-03|Datos de Salud (RGPD)|Acceso no autorizado a diagnósticos o fuga por USB e impresoras.|ALTO|Bloqueo de puertos por políticas centralizadas, RBAC en SGBD/SMB, Pull Printing con tarjeta/PIN y borrado NVRAM de impresoras.|Bajo|
|R-04|Portátiles y Móviles|Robo o extravío en desplazamiento s entre las 4 clínicas.|ALTO|Cifrado BitLocker obligatorio en los 45 portátiles y plataforma|Bajo|

MDM con borrado remoto en los 18 móviles.

|||móviles.|
|---|---|---|
|Red Local de|Colisiones de|Servidor DHCP|
|Clínicas|IP manuales y fallos en ficheros hosts.|centralizado con reservas MAC, DHCP Snooping y DNS interno redundado en OpenLDAP.|

R-05 ALTO Mínimo

### 4.6.2. Plan de Copias de Seguridad (Estrategia 3-2-1 y RAID)

Se distingue de forma estricta entre la tolerancia a fallos físicos de disco (proporcionada por los arreglos RAID 1, RAID 10 y RAID 5) y el respaldo de datos mediante la Estrategia 3-2-1 con Inmutabilidad:

- **3 Copias de la Información:** Los datos primarios en producción sobre SRV-HV02 (RAID 10), una copia local en el servidor dedicado SRV-BKP01 (RAID 5) y una tercera copia externa.
- **2 Soportes Diferentes:** Almacenamiento NVMe en el servidor de producción y almacenamiento independiente en SRV-BKP01 aislado del dominio Windows y protegido con bloqueo de inmutabilidad de 30 días contra borrado o cifrado por ransomware.
- **1 Copia Externa (Off-site):** Replicación nocturna (03:00 h AM) cifrada de extremo a extremo (AES-256) hacia un repositorio Cloud ubicado en la Unión Europea, asegurando la continuidad ante un desastre físico (incendio o inundación) en el CPD de Bilbao.
### 4.6.3. Procedimientos de Restauración y Pruebas de Desastre

- **Objetivos Temporales (RTO y RPO):** RTO máximo de 4 horas para la restitución completa del SGBD y del servidor de ficheros, y RPO inferior a 1 hora gracias al archivado continuo de transacciones.
- **Protocolo de Respuesta a Incidentes y Restauración:** Ante una alerta crítica en Wazuh o Zabbix, el administrador de sistemas aísla el segmento afectado en el Firewall (Contención), restaura el volumen o tablas afectadas desde el repositorio inmutable SRV-BKP01 aplicando los logs transaccionales (Recuperación) y el Director de Operaciones valida el servicio antes de reabrir las agendas. Si existe brecha de datos personales, se notifica a la AEPD en un plazo máximo de 72 horas (Art. 33 RGPD).
### 4.6.4. Registro de Accesos, Trazabilidad y Política de Borrado de Datos

En cumplimiento del Artículo 9 del RGPD, la LOPDGDD (Ley Orgánica 3/2018) y la Ley 41/2002 de Autonomía del Paciente:

- **Trazabilidad y Auditoría de Accesos:** Se registra en Wazuh SIEM cada acceso de lectura o escritura sobre el historial clínico y las carpetas compartidas (usuario nominal, fecha/hora, IP de origen y operación), custodiando los registros de auditoría durante un mínimo de 2 años.
- **Política de Retención y Bloqueo Legal:** Los historiales clínicos se conservan durante un mínimo legal de 5 años desde la fecha de alta del tratamiento (fecha_alta), y las

facturas durante 6 años por normativa tributaria y mercantil. Si un paciente solicita la

- supresión dentro del periodo de conservación obligatoria, se aplica bloqueo lógico del registro en la base de datos (oculto para el personal clínico y de recepción, disponible solo ante requerimiento judicial o sanitario).
- **Política de Borrado Seguro de Soportes:** Superados los plazos legales, se ejecuta la purga definitiva de los datos. Los discos duros de los 45 equipos con Windows 7, los 2 servidores antiguos y la memoria NVRAM de las 12 impresoras se someten a borrado criptográfico o destrucción física certificada bajo la norma NIST SP 800-88.
# 5. Pruebas

Se documentan los resultados obtenidos tras ejecutar la batería de pruebas de validación definidas en la sección 3:

|Código|Prueba Ejecutada|Procedimiento Técnico / Herramienta|Resultado y Evidencia de Éxito|
|---|---|---|---|
|PRB-01|Aislamiento de Red y Firewall|Escaneo nmap -sS -Pn 10.10.1.160/28 desde VLAN 99 (Invitados) hacia VLAN 20 y VLAN 60.|SUPERADA: 100% de paquetes descartados por las ACLs del Firewall; nula visibilidad de la red médica.|
|PRB-02|Acceso Remoto VPN y Bloqueo OpenLDAP|Intento de conexión VPN sin segundo factor MFA y 5 intentos fallidos de login en OpenLDAP.|SUPERADA: Acceso VPN denegado y bloqueo automático de la cuenta mediante ppolicy al 5º fallo (Evento registrado en logs de auditoría en Wazuh).|
|PRB-03|Mínimo Privilegio en Ficheros SMB|Intento de acceso con usuario de GG_Recepcion a \\rehabia.internal\dfs\Dire ccion y Documentacion_Clinica.|SUPERADA: Carpetas ocultas por ABE y denegación explícita (Access Denied) por permisos NTFS al forzar ruta UNC.|
|PRB-04|Integridad y Roles en el SGBD|Ejecución de SELECT * FROM historial_clinico con rol_recepcion e inserción de cita solapada.|SUPERADA: Denegación de privilegios SQL a recepción y rollback automático ante cita duplicada en misma sala/hora.|
|PRB-05|Simulacro de Disaster Recovery|Extracción de 1 disco en el RAID 5 de SRV-BKP01, borrado de tabla clínica y restauración desde copia inmutable.|SUPERADA: El arreglo RAID 5 continúa operando sin pérdida y la base de datos se restaura íntegramente en 38 minutos (RTO < 4h).|

# 6. Conclusiones

## 6.1. Grado de Cumplimiento de Objetivos y Alcance del Proyecto

La intervención de NeuTroN transforma una infraestructura plana, obsoleta y expuesta en una arquitectura empresarial segmentada, redundada y alineada con el RGPD para las cuatro clínicas de Rehabia (Bilbao, Barakaldo, Getxo y Durango). Se han erradicado los puntos únicos de fallo mediante servidores en RAID y protección SAI, se han eliminado las colisiones de red mediante DHCP/DNS integrados en OpenLDAP y se ha centralizado la información clínica y administrativa en un SGBD normalizado en 3FN y un servidor SMBv3 bajo el principio de mínimo privilegio.

Siguiendo un criterio de transparencia documental, quedan completamente implementados y validados el diseño de red multi-sede, el control de identidades y directivas centralizadas, la estructura relacional de la base de datos y el sistema de respaldos 3-2-1, quedando supeditado a la entrega del recuento final por parte del cliente el enrolamiento efectivo de los 18 terminales móviles en el MDM y la conexión física del listado definitivo de equipos terapéuticos en la VLAN 70 ya aprovisionada.

## 6.2. Roadmap de Evolución y Mejora Continua (6 - 12 - 24 Meses)

|Horizonte Temporal|Actuación Priorizada|Riesgo Residual Mitigado|Responsable|
|---|---|---|---|
|Corto Plazo (Mes 1 - 3)|Puesta en producción del CPD en Bilbao, retirada y destrucción certificada de discos de los 45 equipos Windows 7 y cierre de RDP.|Intrusión por ransomware y parada operativa por avería de los servidores heredados.|Equipo NeuTroN + Dirección de Operaciones|
|Medio Plazo (Mes 6)|Inscripción de los 18 móviles en Microsoft Intune (MDM), lectores RFID para Pull Printing en las 12 impresoras y formación RGPD a la plantilla.|Pérdida de móviles en desplazamientos, documentos olvidados en impresoras y ataques de phishing.|Consultor de Sistemas (NeuTroN) + RRHH|
|Largo Plazo (Mes 12)|Doble acometida de fibra óptica con Failover 5G en las 4 sedes y clúster de Alta Disponibilidad (HA activo-pasivo) para el SGBD.|Caída del proveedor de telecomunicaciones que deje incomunicada una clínica periférica.|Consultor de Redes y DBA (NeuTroN)|
|Expansión (Mes 24)|Auditoría externa ISO/IEC 27001 y despliegue de una 5ª clínica aplicando la plantilla modular de red (10.50.0.0/16).|Fricción técnica en la expansión geográfica y exigencias de seguridad en conciertos sanitarios.|Dirección de Rehabia + DPO|

# 7. Bibliografía y Normativas Referenciadas

- **Reglamento (UE) 2016/679 del Parlamento Europeo y del Consejo (RGPD):** Artículos 5 (Principios relativos al tratamiento), 9 (Tratamiento de categorías especiales de datos personales-Datos relativos a la salud), 32 (Seguridad del tratamiento) y 33 (Notificación de una violación de la seguridad de los datos personales).
- **Ley Orgánica 3/2018, de 5 de diciembre (LOPDGDD):** Protección de Datos Personales y garantía de los derechos digitales en el ordenamiento jurídico español.
- **Ley 41/2002, de 14 de noviembre:** Básica reguladora de la autonomía del paciente y de derechos y obligaciones en materia de información y documentación clínica (plazos legales de conservación de historias clínicas).
- **NIST Special Publication 800-88 Rev. 1:** Guidelines for Media Sanitization (estándar técnico aplicado en la purga y destrucción de discos de equipos Windows 7 y memorias NVRAM de impresoras).
- **INCIBE (Instituto Nacional de Ciberseguridad):** Guías de copias de seguridad (regla 3-2-1), control de acceso basado en roles (RBAC) y seguridad en dispositivos móviles (MDM/BYOD) para PYMEs.
- **Documentación Técnica de Referencia:** Microsoft Windows Server Active Directory Domain Services Documentation, PostgreSQL / MariaDB Official Documentation y RFC 1918 (Address Allocation for Private Internets).
#!/usr/bin/env python3
"""Genera 03-seed-data.sql y 01-rehabia-dit.ldif coherentes entre sí (150 empleados)."""
import hashlib, os, random, sys, unicodedata, base64
from datetime import date, timedelta

OUT = sys.argv[1]
random.seed(2026)

SEDES = [
    ("Bilbao", "Gran Via Don Diego Lopez de Haro 45, Bilbao", "944100100", "BIO",
     dict(Clinico=55, Recepcion=9, Administracion=7, Direccion=4)),
    ("Barakaldo", "Herriko Plaza 12, Barakaldo", "944200200", "BAR",
     dict(Clinico=19, Recepcion=4, Administracion=3, Direccion=4)),
    ("Getxo", "Calle Mayor 18, Las Arenas - Getxo", "944300300", "GTX",
     dict(Clinico=17, Recepcion=4, Administracion=3, Direccion=1)),
    ("Durango", "Ezkurdi Plaza 8, Durango", "944400400", "DUR",
     dict(Clinico=14, Recepcion=3, Administracion=2, Direccion=1)),
]
# Empleados ya existentes en el seed original (ids 1..7), se conservan tal cual.
EXISTING = [
    (1, "16050001A", "Lucas", "Martin", "Direccion", None, None, "600100001", "lmartin", "Director de Operaciones"),
    (1, "16050002B", "Ane", "Garcia", "Clinico", "Fisioterapia Deportiva y Suelo Pelvico", "COL-BIZ-4512", "600100002", "agarcia_fisio", "Fisioterapeuta Colegiada"),
    (1, "16050003C", "Marta", "Ruiz", "Recepcion", None, None, "600100003", "mruiz_rec", "Recepcionista"),
    (1, "16050004D", "Jon", "Ortiz", "Administracion", None, None, "600100004", "jortiz_adm", "Administracion y Facturacion"),
    (2, "16050005E", "Iker", "Etxebarria", "Clinico", "Rehabilitacion Traumatologica", "COL-BIZ-4890", "600200001", "ietxebarria_fisio", "Fisioterapeuta Colegiado"),
    (3, "16050006F", "Amaia", "Aguirre", "Clinico", "Fisioterapia Neurologica", "COL-BIZ-5011", "600300001", "aaguirre_fisio", "Fisioterapeuta Colegiada"),
    (4, "16050007G", "Gorka", "Bilbao", "Clinico", "Terapia Manual y Punción Seca", "COL-BIZ-5120", "600400001", "gbilbao_fisio", "Fisioterapeuta Colegiado"),
]
NOMBRES = ["Aitor","Maite","Xabier","Leire","Mikel","Itziar","Unai","Nerea","Asier","Irati","Oier","Ainhoa","Eneko","Uxue",
           "Ander","Garazi","Beñat","Lorea","Julen","Naiara","Josu","Edurne","Imanol","Miren","Koldo","Idoia","Peio","Saioa",
           "Carlos","Laura","David","Sara","Pablo","Elena","Sergio","Lucia","Raul","Paula","Diego","Marina","Hector","Claudia",
           "Ivan","Alba","Adrian","Carmen","Javier","Sofia","Daniel","Rocio","Rafael","Irene","Ruben","Silvia","Alvaro","Noelia"]
APELLIDOS = ["Uriarte","Zubiaur","Larrañaga","Ibarra","Goikoetxea","Arana","Lekuona","Mendizabal","Olazabal","Urrutia",
             "Garate","Elorza","Bengoetxea","Landa","Zabala","Arrieta","Echeverria","Ugarte","Basterra","Otxoa",
             "Sanchez","Lopez","Fernandez","Gomez","Perez","Gonzalez","Rodriguez","Diaz","Moreno","Navarro",
             "Torres","Dominguez","Vazquez","Ramos","Gil","Serrano","Blanco","Molina","Castro","Ortega",
             "Delgado","Santos","Marin","Iglesias","Medina","Cortes","Vega","Rubio","Prieto","Pascual"]
ESPECIALIDADES = ["Fisioterapia Deportiva","Rehabilitacion Traumatologica","Fisioterapia Neurologica","Terapia Manual",
                  "Fisioterapia Respiratoria","Suelo Pelvico","Fisioterapia Geriatrica","Punción Seca y Electrolisis",
                  "Readaptacion Deportiva","Fisioterapia Pediatrica","Linfodrenaje","Osteopatia"]
TITULOS = {"Clinico": "Fisioterapeuta Colegiado/a", "Recepcion": "Recepcionista",
           "Administracion": "Administracion y Facturacion", "Direccion": "Coordinacion y Direccion"}
SUFIJO = {"Clinico": "_fisio", "Recepcion": "_rec", "Administracion": "_adm", "Direccion": ""}
GID = {"Direccion": 5001, "Administracion": 5002, "Recepcion": 5003, "Clinico": 5004}
PASS = {"Direccion": "Password_Dir_2026!", "Administracion": "Password_Adm_2026!",
        "Recepcion": "Password_Rec_2026!", "Clinico": "Password_Clin_2026!"}
GRUPO = {"Direccion": "gg_direccion", "Administracion": "gg_administracion", "Recepcion": "gg_recepcion", "Clinico": "gg_fisios"}
DEPT_OU = {"Clinico": "Clinica", "Recepcion": "Recepcion", "Administracion": "Administracion", "Direccion": "Direccion"}
PREFIJO_EQ = {"Clinico": "CLI", "Recepcion": "REC", "Administracion": "ADM", "Direccion": "DIR"}


def ascii_(s):
    return unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode()


def dni(n):
    return f"{n:08d}{'TRWAGMYFPDXBNJZSQVHLCKE'[n % 23]}"


def ssha(pw):
    salt = os.urandom(4)
    return "{SSHA}" + base64.b64encode(hashlib.sha1(pw.encode() + salt).digest() + salt).decode()


# ---------------------------------------------------------------- empleados
emps = []  # dict por empleado
used_uid = set(e[8] for e in EXISTING)
used_name = set((e[2], e[3]) for e in EXISTING)
for e in EXISTING:
    emps.append(dict(sede=e[0], dni=e[1], nombre=e[2], apellido=e[3], rol=e[4], esp=e[5], col=e[6],
                     tel=e[7], uid=e[8], titulo=e[9]))
need = {(i + 1, r): n for i, s in enumerate(SEDES) for r, n in s[4].items()}
for e in emps:
    need[(e["sede"], e["rol"])] -= 1
seq_dni, seq_col, seq_tel = 20000000, 6000, {1: 100100, 2: 200100, 3: 300100, 4: 400100}
for (sede, rol), n in sorted(need.items()):
    for _ in range(n):
        while True:
            nom, ape = random.choice(NOMBRES), random.choice(APELLIDOS)
            uid = ascii_((nom[0] + ape).lower()).replace(" ", "") + SUFIJO[rol]
            if uid not in used_uid and (nom, ape) not in used_name:
                break
        used_uid.add(uid); used_name.add((nom, ape))
        seq_dni += 7919; seq_col += 1; seq_tel[sede] += 1
        emps.append(dict(sede=sede, dni=dni(seq_dni), nombre=nom, apellido=ape, rol=rol,
                         esp=random.choice(ESPECIALIDADES) if rol == "Clinico" else None,
                         col=f"COL-BIZ-{seq_col}" if rol == "Clinico" else None,
                         tel=f"6{seq_tel[sede]:08d}"[:9], uid=uid, titulo=TITULOS[rol]))
# orden estable: ids 1..7 intactos, resto por sede/rol
for i, e in enumerate(emps, 1):
    e["id"] = i
    e["uidnum"] = 10000 + i
    # apellido compuesto simple para el 2º apellido
    e["ap2"] = random.choice(APELLIDOS) if i > 7 else None
assert len(emps) == 150
for s_i, s in enumerate(SEDES, 1):
    for r, n in s[4].items():
        assert sum(1 for e in emps if e["sede"] == s_i and e["rol"] == r) == n, (s[0], r)


def full(e):
    return f"{e['nombre']} {e['apellido']}" + (f" {e['ap2']}" if e["ap2"] else "")


def q(s):
    return "NULL" if s is None else "'" + str(s).replace("'", "''") + "'"


# ---------------------------------------------------------------- salas
salas = []  # (id, sede, nombre, equip)
EQ = ["Camilla hidraulica, Electroterapia", "Camilla electrica, Ultrasonidos, Magnetoterapia",
      "Camilla hidraulica, Diatermia INDIBA", "Camilla electrica, Ondas de choque", "Camilla hidraulica, Laser terapeutico"]
NSAL = {1: 10, 2: 5, 3: 4, 4: 3}
fixed_sal = {1: [("Box 1 - Bilbao", "Camilla hidraulica, Ecografo musculoesqueletico, Electroterapia"),
                 ("Gimnasio Rehabilitacion - Bilbao", "Poleas, Bicicleta ergometrica, Espalderas, Bosu")],
             2: [("Box 1 - Barakaldo", "Camilla electrica, Ultrasonidos, Magnetoterapia")],
             3: [("Box 1 - Getxo", "Camilla hidraulica, Diatermia INDIBA")],
             4: [("Box 1 - Durango", "Camilla electrica, Ondas de choque")]}
# El seed original ordena: 1,1,2,3,4 -> se conserva y se amplía a continuación
orden = [(1, 0), (1, 1), (2, 0), (3, 0), (4, 0)]
for sid, idx in orden:
    n, eq = fixed_sal[sid][idx]
    salas.append((len(salas) + 1, sid, n, eq))
for sid in (1, 2, 3, 4):
    nombre_sede = SEDES[sid - 1][0]
    have = sum(1 for s in salas if s[1] == sid)
    k = 1 if sid != 1 else 1
    while have < NSAL[sid]:
        k += 1
        if sid == 1 and have == NSAL[sid] - 1:
            n, eq = f"Sala Suelo Pelvico - {nombre_sede}", "Biofeedback, Camilla electrica, Electroestimulacion"
        else:
            n, eq = f"Box {k} - {nombre_sede}", EQ[(k + sid) % len(EQ)]
        salas.append((len(salas) + 1, sid, n, eq)); have += 1

# ---------------------------------------------------------------- pacientes
PAC_N = 60
pacientes = [("78900111X", "Unai Mendoza", "1988-05-14", "Alameda Urquijo 22, Bilbao", "611223344", "2026-09-10", None),
             ("78900222Y", "Nerea Larrinaga", "1995-11-03", "Avenida Libertad 10, Barakaldo", "622334455", "2026-10-01", None)]
CALLES = ["Calle Ercilla","Calle Autonomia","Avenida Zumalacarregui","Calle Iparraguirre","Calle Licenciado Poza",
          "Calle Tolosa","Calle Zugazarte","Avenida Algorta","Calle Andra Mari","Calle Santa Maria"]
LOC = {1: "Bilbao", 2: "Barakaldo", 3: "Getxo", 4: "Durango"}
pac_sede = {1: 1, 2: 2}
while len(pacientes) < PAC_N:
    nom, a1, a2 = random.choice(NOMBRES), random.choice(APELLIDOS), random.choice(APELLIDOS)
    sd = random.choices([1, 2, 3, 4], [40, 25, 20, 15])[0]
    seq_dni += 7907
    nac = date(1945, 1, 1) + timedelta(days=random.randint(0, 365 * 70))
    ing = date(2026, 6, 1) + timedelta(days=random.randint(0, 130))
    pacientes.append((dni(seq_dni), f"{nom} {a1} {a2}", nac.isoformat(),
                      f"{random.choice(CALLES)} {random.randint(1, 80)}, {LOC[sd]}",
                      f"6{random.randint(10000000, 99999999)}", ing.isoformat(), None))
    pac_sede[len(pacientes)] = sd
# Algún alta antigua y un bloqueo RGPD ilustrativo
pacientes[10] = pacientes[10][:6] + ("2026-09-20",)
pacientes[11] = pacientes[11][:6] + ("2026-08-30",)

ANTEC = ["Lumbalgia mecanica cronica de 2 anos de evolucion.", "Cervicalgia postural asociada a trabajo de oficina.",
         "Fractura de radio distal izquierdo operada en 2025.", "Protesis total de rodilla derecha (2025).",
         "Esguince grado II de tobillo recurrente.", "Tendinopatia del manguito rotador hombro derecho.",
         "Ictus isquemico en 2024 con hemiparesia leve residual.", "Postoperatorio de menisco interno rodilla izquierda.",
         "Fascitis plantar bilateral.", "Escoliosis idiopatica del adolescente en seguimiento.",
         "Epicondilitis lateral de codo derecho.", "Hernia discal cervical C5-C6."]
ALERG = ["Sin alergias conocidas.", "Alergia al latex.", "Alergia a la penicilina.", "Intolerancia a AINEs.",
         "Marcapasos: contraindicada electroterapia en region toracica.", "Alergia a geles de ultrasonidos con parabenos.",
         "Anticoagulado: precaucion con terapia manual profunda.", "Sin alergias conocidas."]
MOTIVOS = ["Dolor lumbar irradiado a miembro inferior.", "Limitacion de movilidad cervical.", "Dolor en hombro al elevar el brazo.",
           "Rigidez postquirurgica de rodilla.", "Dolor plantar matutino.", "Inestabilidad de tobillo tras esguince.",
           "Debilidad muscular tras inmovilizacion.", "Dolor de codo al agarrar objetos."]
DIAG = ["Lumbociatalgia mecanica con contractura paravertebral.", "Cervicalgia con disfuncion articular C3-C5.",
        "Sindrome subacromial con tendinopatia supraespinoso.", "Artrofibrosis postquirurgica de rodilla.",
        "Fascitis plantar con acortamiento de cadena posterior.", "Inestabilidad cronica lateral de tobillo.",
        "Atrofia muscular por desuso de cuadriceps.", "Epicondilitis lateral con dolor a la prension."]
TECN = ["Terapia manual y movilizacion articular.", "Electroterapia TENS y calor superficial.",
        "Ejercicio terapeutico progresivo y propiocepcion.", "Punción seca y estiramientos.",
        "Ultrasonidos terapeuticos y masaje funcional.", "Ondas de choque radiales.", "Vendaje neuromuscular y reeducacion postural."]

# ---------------------------------------------------------------- SQL
sql = []
w = sql.append
w("-- ============================================================================")
w("-- DATOS DE SEMILLA OFICIALES - CLINICA REHABIA (4 SEDES, 150 EMPLEADOS)")
w("-- Generado de forma determinista: los 7 empleados / 2 pacientes originales conservan su id.")
w("-- Plantilla: Bilbao 75 | Barakaldo 30 | Getxo 25 | Durango 20  (105 Clinico, 20 Recepcion, 15 Admin, 10 Direccion)")
w("-- ============================================================================\n")
w("INSERT INTO sedes (nombre_sede, direccion, telefono) VALUES")
w(",\n".join(f"({q(s[0])}, {q(s[1])}, {q(s[2])})" for s in SEDES) + ";\n")
w("INSERT INTO empleados (id_sede_base, dni, nombre_apellidos, rol_departamento, especialidad, num_colegiado, telefono, activo) VALUES")
w(",\n".join(f"({e['sede']}, {q(e['dni'])}, {q(full(e))}, {q(e['rol'])}, {q(e['esp'])}, {q(e['col'])}, {q(e['tel'])}, TRUE)" for e in emps) + ";\n")
w("INSERT INTO salas (id_sede, nombre_sala, equipamiento_sala) VALUES")
w(",\n".join(f"({s[1]}, {q(s[2])}, {q(s[3])})" for s in salas) + ";\n")
w("INSERT INTO pacientes (dni, nombre_apellidos, fecha_nacimiento, direccion, numero_emergencia, fecha_ingreso, fecha_alta, bloqueado_rgpd) VALUES")
w(",\n".join(f"({q(p[0])}, {q(p[1])}, {q(p[2])}, {q(p[3])}, {q(p[4])}, {q(p[5])}, {q(p[6])}, {'TRUE' if i == 12 else 'FALSE'})"
             for i, p in enumerate(pacientes, 1)) + ";\n")

# historial clinico: pacientes 1,2 originales
hist = [("Rotura parcial previa del ligamento cruzado anterior (LCA) rodilla derecha en 2023.", "Alergia al ibuprofeno (AINEs) y al esparadrapo con latex."),
        ("Hernia discal L4-L5 diagnosticada por RMN.", "Portadora de implante metalico lumbar (Contraindicada diatermia profunda en zona lumbar).")]
for _ in range(2, PAC_N):
    hist.append((random.choice(ANTEC), random.choice(ALERG)))
w("INSERT INTO historial_clinico (id_paciente, antecedentes_medicos, alergias_contraindicaciones) VALUES")
w(",\n".join(f"({i}, {q(a)}, {q(b)})" for i, (a, b) in enumerate(hist, 1)) + ";\n")

# tratamientos
trat = [("Sesion Fisioterapia Avanzada (50 min)", 45.00), ("Sesion Readaptacion Deportiva con Ecografia", 55.00),
        ("Bono 5 Sesiones Fisioterapia General", 200.00), ("Valoracion Inicial Fisioterapeutica", 40.00),
        ("Sesion Fisioterapia General (30 min)", 35.00), ("Punción Seca", 50.00), ("Electrolisis Percutanea (EPI)", 60.00),
        ("Terapia Manual Osteopatica", 55.00), ("Ondas de Choque", 50.00), ("Sesion Suelo Pelvico", 50.00),
        ("Fisioterapia Neurologica (60 min)", 60.00), ("Bono 10 Sesiones Fisioterapia General", 350.00),
        ("Bono 5 Sesiones Readaptacion Deportiva", 250.00), ("Vendaje Neuromuscular", 25.00)]
w("INSERT INTO tratamientos (nombre_tratamiento, precio) VALUES")
w(",\n".join(f"({q(n)}, {p:.2f})" for n, p in trat) + ";\n")

# citas
clinicos_por_sede = {s: [e for e in emps if e["sede"] == s and e["rol"] == "Clinico"] for s in (1, 2, 3, 4)}
salas_por_sede = {s: [x for x in salas if x[1] == s] for s in (1, 2, 3, 4)}
citas = [(1, 2, 1, "2026-10-30 10:00:00", "Valoracion Inicial y Ecografia", "Realizada"),
         (2, 5, 3, "2026-10-30 11:00:00", "Sesion Rehabilitacion Columna", "Programada")]
busy_f = {(c[1], c[3]) for c in citas}; busy_s = {(c[2], c[3]) for c in citas}
TIPOS = ["Valoracion Inicial", "Sesion Fisioterapia", "Sesion Rehabilitacion", "Revision y Alta", "Readaptacion Deportiva", "Sesion Suelo Pelvico"]
base = date(2026, 10, 5)
while len(citas) < 150:
    pid = random.randint(3, PAC_N)
    if pid in (11, 12):  # pacientes ya dados de alta
        continue
    sd = pac_sede[pid]
    f = random.choice(clinicos_por_sede[sd]); sl = random.choice(salas_por_sede[sd])
    d = base + timedelta(days=random.randint(0, 45))
    if d.weekday() >= 5:
        continue
    ts = f"{d.isoformat()} {random.choice(range(9, 20))}:{random.choice(['00', '30'])}:00"
    if (f["id"], ts) in busy_f or (sl[0], ts) in busy_s:
        continue
    busy_f.add((f["id"], ts)); busy_s.add((sl[0], ts))
    if d < date(2026, 11, 4):
        est = random.choices(["Realizada", "Cancelada", "No_Asiste"], [85, 8, 7])[0]
    else:
        est = random.choices(["Programada", "Cancelada"], [92, 8])[0]
    citas.append((pid, f["id"], sl[0], ts, random.choice(TIPOS), est))
citas_ord = citas[:2] + sorted(citas[2:], key=lambda c: c[3])
w("INSERT INTO citas (id_paciente, id_fisioterapeuta, id_sala, fecha_hora, tipo_cita, estado_cita) VALUES")
w(",\n".join(f"({c[0]}, {c[1]}, {c[2]}, {q(c[3])}, {q(c[4])}, {q(c[5])})" for c in citas_ord) + ";\n")
citas = citas_ord

# evaluaciones: primera cita realizada de cada paciente (hist id == paciente id)
evals, seen = [], set()
for i, c in enumerate(citas, 1):
    if c[5] == "Realizada" and c[0] not in seen:
        seen.add(c[0])
        if i == 1:
            evals.append((1, 1, "Dolor agudo en cara anterior de rodilla derecha tras carrera continua.",
                          "Tendinopatia rotuliana proximal con inestabilidad funcional residual."))
        else:
            k = random.randrange(len(MOTIVOS))
            evals.append((c[0], i, MOTIVOS[k], DIAG[k]))
w("INSERT INTO evaluaciones_clinicas (id_historial, id_cita, motivo_consulta, diagnostico_fisioterapeutico) VALUES")
w(",\n".join(f"({a}, {b}, {q(m)}, {q(d)})" for a, b, m, d in evals) + ";\n")

# ejercicios
ejer = [("Sentadilla Excentrica en Cuña Declinada", "Rodilla / Cuadriceps", "Bajar lentamente en 4 segundos sobre la pierna afectada en tabla inclinada 25 grados."),
        ("Puente de Gluteo", "Lumbar / Gluteos", "Tumbado boca arriba, elevar la pelvis manteniendo 3 s y bajar de forma controlada."),
        ("Bird-Dog", "Lumbar / Core", "En cuadrupedia extender brazo y pierna contraria manteniendo la columna neutra."),
        ("Estiramiento de Isquiotibiales", "Cadena posterior", "Sentado con pierna extendida, inclinar el tronco 30 s sin dolor."),
        ("Rotaciones Externas con Banda", "Hombro", "Codo pegado al cuerpo a 90 grados, rotar contra banda elastica."),
        ("Retraccion Cervical (Chin Tuck)", "Cervical", "Llevar la barbilla hacia atras manteniendo la mirada al frente 5 s."),
        ("Elevacion de Talones", "Tobillo / Gemelo", "De pie, subir sobre las puntas 3 s y bajar en 3 s."),
        ("Propiocepcion en Bosu", "Tobillo / Rodilla", "Mantener equilibrio unipodal sobre bosu 30 s."),
        ("Estiramiento de Fascia Plantar", "Pie", "Traccion de dedos hacia la tibia manteniendo 30 s."),
        ("Press de Pared (Wall Slide)", "Hombro / Escapula", "Deslizar antebrazos por la pared elevando brazos en V."),
        ("Extension de Rodilla en Camilla", "Rodilla / Cuadriceps", "Extension terminal con lastre ligero y contraccion isometrica 2 s."),
        ("Respiracion Diafragmatica", "Core / Suelo pelvico", "Inspirar por la nariz expandiendo el abdomen y espirar lentamente."),
        ("Ejercicios de Kegel", "Suelo pelvico", "Contraer suelo pelvico 5 s y relajar 5 s en series."),
        ("Movilizacion Neural de Nervio Ciatico", "Miembro inferior", "Sentado, extension alterna de rodilla con dorsiflexion de tobillo."),
        ("Marcha con Obstaculos", "Neurologico", "Caminar esquivando conos para mejorar control motor y equilibrio.")]
w("INSERT INTO ejercicios (nombre, zona_corporal, instrucciones) VALUES")
w(",\n".join(f"({q(a)}, {q(b)}, {q(c)})" for a, b, c in ejer) + ";\n")

# planes (uno por paciente evaluado) + sesiones + pautas
planes = []
for ev in evals:
    pid = ev[0]
    cit = citas[ev[1] - 1]
    fi = cit[3][:10]
    ff = (date.fromisoformat(fi) + timedelta(days=random.choice([30, 45, 60]))).isoformat()
    planes.append((pid, cit[1], fi, ff, "Eliminar dolor tendinoso y recuperar fuerza excentrica de cuadriceps sin dolor." if pid == 1
                   else f"Recuperar funcionalidad y reducir dolor: {DIAG[MOTIVOS.index(ev[2])].rstrip('.').lower()}."))
w("INSERT INTO planes_tratamiento (id_paciente, id_fisioterapeuta, fecha_inicio, fecha_fin_estimada, objetivo_general) VALUES")
w(",\n".join(f"({a}, {b}, {q(c)}, {q(d)}, {q(e)})" for a, b, c, d, e in planes) + ";\n")
plan_de = {p[0]: i for i, p in enumerate(planes, 1)}
ses_rows = []
for i, c in enumerate(citas, 1):
    if c[5] == "Realizada" and c[0] in plan_de:
        ses_rows.append((plan_de[c[0]], i, "Electrolisis percutanea intratisular (EPI) ecoguiada y terapia manual miofascial." if i == 1 else random.choice(TECN)))
w("INSERT INTO sesiones_evolucion (id_plan, id_cita, tecnicas_aplicadas) VALUES")
w(",\n".join(f"({a}, {b}, {q(t)})" for a, b, t in ses_rows) + ";\n")
pautas = [(1, 1, 3, 12)]
for pl in range(2, len(planes) + 1):
    for ej in random.sample(range(2, len(ejer) + 1), random.choice([2, 3])):
        pautas.append((pl, ej, random.choice([2, 3, 4]), random.choice([8, 10, 12, 15])))
w("INSERT INTO pautas_ejercicios (id_plan, id_ejercicio, series, repeticiones) VALUES")
w(",\n".join(f"({a}, {b}, {c}, {d})" for a, b, c, d in pautas) + ";\n")

# bonos (bono 1 original) , facturas, lineas, pagos
bonos = [(1, 3, 5, 4, "2026-10-30")]
for pid in random.sample(range(3, PAC_N + 1), 18):
    tid, tot = random.choice([(3, 5), (12, 10), (13, 5)])
    bonos.append((pid, tid, tot, random.randint(0, tot), (date(2026, 9, 1) + timedelta(days=random.randint(0, 60))).isoformat()))
w("INSERT INTO bonos_paciente (id_paciente, id_tratamiento, sesiones_totales, sesiones_restantes, fecha_compra) VALUES")
w(",\n".join(f"({a}, {b}, {c}, {d}, {q(e)})" for a, b, c, d, e in bonos) + ";\n")

facturas, lineas, pagos = [(1, "REH-2026-00001", "2026-10-30", "Pagada")], [(1, 3, 1, 1, 200.00)], [(1, "2026-10-30", 200.00, "Tarjeta")]
n = 1
precio = {i: p for i, (_, p) in enumerate(trat, 1)}
for bi, b in enumerate(bonos[1:], 2):
    n += 1
    est = random.choices(["Pagada", "Pendiente", "Anulada"], [75, 20, 5])[0]
    fecha = b[4]
    facturas.append((b[0], f"REH-2026-{n:05d}", fecha, est))
    lineas.append((n, b[1], bi, 1, float(precio[b[1]])))
    if est == "Pagada":
        pagos.append((n, fecha, float(precio[b[1]]), random.choice(["Tarjeta", "Transferencia", "Efectivo"])))
# facturas sueltas por sesiones (sin bono)
for c in random.sample([c for c in citas if c[5] == "Realizada"], 25):
    n += 1
    tid = random.choice([1, 2, 5, 6, 7, 8, 9, 10, 14])
    cant = random.choice([1, 1, 2])
    est = random.choices(["Pagada", "Pendiente"], [70, 30])[0]
    fecha = c[3][:10]
    facturas.append((c[0], f"REH-2026-{n:05d}", fecha, est))
    lineas.append((n, tid, None, cant, float(precio[tid])))
    if est == "Pagada":
        pagos.append((n, fecha, cant * float(precio[tid]), random.choice(["Tarjeta", "Transferencia", "Efectivo"])))
w("INSERT INTO facturas (id_paciente, numero_factura, fecha_emision, estado) VALUES")
w(",\n".join(f"({a}, {q(b)}, {q(c)}, {q(d)})" for a, b, c, d in facturas) + ";\n")
w("-- monto_total se recalcula con el trigger trg_recalcular_total_factura al insertar las lineas")
w("INSERT INTO lineas_factura (id_factura, id_tratamiento, id_bono, cantidad, precio_unitario) VALUES")
w(",\n".join(f"({a}, {b}, {'NULL' if c is None else c}, {d}, {e:.2f})" for a, b, c, d, e in lineas) + ";\n")
w("INSERT INTO pagos (id_factura, fecha_pago, importe, metodo_pago) VALUES")
w(",\n".join(f"({a}, {q(b)}, {c:.2f}, {q(d)})" for a, b, c, d in pagos) + ";\n")
open(os.path.join(OUT, "03-seed-data.sql"), "w").write("\n".join(sql))

# ---------------------------------------------------------------- LDIF
B = "dc=rehabia,dc=internal"
L = []
a = L.append
a("# =============================================================================")
a("# ARBOL DIT OPENLDAP - CLINICA REHABIA (dc=rehabia,dc=internal)")
a("# Reparto oficial: Bilbao (75), Barakaldo (30), Getxo (25), Durango (20) = 150 cuentas nominales")
a("# Estructura: ou=<Sede> / ou=<Departamento> / (ou=Usuarios | ou=Equipos)")
a("# Generado por script; los 4 usuarios originales conservan uid y contrasena.")
a("# =============================================================================\n")
a(f"dn: ou=Sedes,{B}\nobjectClass: organizationalUnit\nou: Sedes\ndescription: Raiz de las 4 clinicas de Rehabia\n")
for si, s in enumerate(SEDES, 1):
    nm, _, _, code, dist = s
    tot = sum(dist.values())
    tipo = "Sede Central" if si == 1 else "Sede Periferica"
    a(f"# --- SEDE {nm.upper()} ({tot} Empleados: {dist['Clinico']} Clinica, {dist['Recepcion']} Recepcion, {dist['Administracion']} Admin, {dist['Direccion']} Direccion) ---")
    a(f"dn: ou={nm},ou=Sedes,{B}\nobjectClass: organizationalUnit\nou: {nm}\ndescription: {tipo} {nm} - {tot} empleados\n")
    for rol in ("Clinico", "Recepcion", "Administracion", "Direccion"):
        d = DEPT_OU[rol]
        base_ou = f"ou={d},ou={nm},ou=Sedes,{B}"
        a(f"dn: {base_ou}\nobjectClass: organizationalUnit\nou: {d}\ndescription: {d} {nm} - {dist[rol]} empleados\n")
        a(f"dn: ou=Usuarios,{base_ou}\nobjectClass: organizationalUnit\nou: Usuarios\n")
        a(f"dn: ou=Equipos,{base_ou}\nobjectClass: organizationalUnit\nou: Equipos\n")
for ou, desc in (("Servidores", "Servidores del CPD (VLAN 20)"), ("Grupos_Seguridad", "Grupos globales de seguridad RBAC"),
                 ("Cuentas_Admin", "Cuentas administrativas separadas con prefijo adm_"), ("Policies", "Politicas de contrasena ppolicy")):
    a(f"dn: ou={ou},{B}\nobjectClass: organizationalUnit\nou: {ou}\ndescription: {desc}\n")

a("# --- USUARIOS NOMINALES (150) ---")
by_group = {g: [] for g in GRUPO.values()}
for e in emps:
    nm = SEDES[e["sede"] - 1][0]
    d = DEPT_OU[e["rol"]]
    dn = f"uid={e['uid']},ou=Usuarios,ou={d},ou={nm},ou=Sedes,{B}"
    cn = full(e)
    sn = e["apellido"] + (f" {e['ap2']}" if e["ap2"] else "")
    pw = PASS[e["rol"]] if e["id"] <= 4 else ssha(PASS[e["rol"]])
    L.append(f"dn: {dn}\nobjectClass: inetOrgPerson\nobjectClass: posixAccount\nobjectClass: shadowAccount\n"
             f"uid: {e['uid']}\ncn: {ascii_(cn)}\nsn: {ascii_(sn)}\ngivenName: {ascii_(e['nombre'])}\n"
             f"mail: {e['uid']}@rehabia.internal\ntitle: {e['titulo']}\ndepartmentNumber: {d}\nl: {nm}\n"
             f"telephoneNumber: {e['tel']}\nemployeeNumber: {e['id']}\n"
             f"uidNumber: {e['uidnum']}\ngidNumber: {GID[e['rol']]}\nhomeDirectory: /home/{e['uid']}\n"
             f"loginShell: /bin/bash\nuserPassword: {pw}\n")
    by_group[GRUPO[e["rol"]]].append(e["uid"])

a("# --- EQUIPOS (un puesto por empleado) ---")
cnt = {}
for e in emps:
    nm, code = SEDES[e["sede"] - 1][0], SEDES[e["sede"] - 1][3]
    d = DEPT_OU[e["rol"]]
    key = (e["sede"], e["rol"]); cnt[key] = cnt.get(key, 0) + 1
    host = f"PC-{code}-{PREFIJO_EQ[e['rol']]}-{cnt[key]:03d}"
    L.append(f"dn: cn={host},ou=Equipos,ou={d},ou={nm},ou=Sedes,{B}\nobjectClass: device\n"
             f"cn: {host}\nl: {nm}\ndescription: Puesto de {e['titulo']} - {nm} (asignado a {e['uid']})\n"
             f"owner: uid={e['uid']},ou=Usuarios,ou={d},ou={nm},ou=Sedes,{B}\n")

a("# --- SERVIDORES DEL CPD (VLAN 20) ---")
SRV = [("fw-bio-01", "10.10.1.161", "Firewall perimetral NGFW / enrutamiento inter-VLAN"), ("srv-dc01", "10.10.1.162", "DNS autoritativo"),
       ("ldap", "10.10.1.163", "OpenLDAP + ppolicy"), ("dhcp", "10.10.1.164", "DHCP centralizado"),
       ("srv-db01", "10.10.1.165", "PostgreSQL 16 rehabia_db"), ("srv-fs01", "10.10.1.166", "Servidor de ficheros Samba SMBv3"),
       ("srv-bkp01", "10.10.1.167", "Repositorio de backups inmutables 3-2-1"), ("srv-mon01", "10.10.1.168", "Monitorizacion y logs"),
       ("srv-db-adminer", "10.10.1.169", "Adminer (DBA)"), ("srv-web01", "10.10.1.170", "Portal intranet"),
       ("srv-vpn-gw", "10.10.251.2", "Concentrador VPN WireGuard (roadwarrior)")]
for h, ip, ds in SRV:
    L.append(f"dn: cn={h},ou=Servidores,{B}\nobjectClass: device\ncn: {h}\nl: Bilbao\ndescription: {ip} - {ds}\n")

a("# --- CUENTAS ADMINISTRATIVAS SEPARADAS (PREFIJO adm_) ---")
ADMS = [("adm_neutron", "Administrador Sistemas NeuTroN", "NeuTroN", 10999, "Adm_Strong_Password_2026!"),
        ("adm_gdiez", "German Diez (Redes y Seguridad)", "Diez", 10901, None),
        ("adm_agonzalez", "Alvaro Gonzalez (Sistemas e IAM)", "Gonzalez", 10902, None),
        ("adm_apiqueras", "Adrian Piqueras (SGBD y RGPD)", "Piqueras", 10903, None)]
for uid, cn, sn, num, pw in ADMS:
    L.append(f"dn: uid={uid},ou=Cuentas_Admin,{B}\nobjectClass: inetOrgPerson\nobjectClass: posixAccount\nuid: {uid}\n"
             f"cn: {cn}\nsn: {sn}\nuidNumber: {num}\ngidNumber: 5099\nhomeDirectory: /home/{uid}\n"
             f"userPassword: {pw or ssha('Adm_Strong_Password_2026!')}\n")

a("# --- GRUPOS POSIX RBAC ---")
GDESC = {"gg_direccion": ("Coordinacion y Direccion", 5001), "gg_administracion": ("Administracion y Facturacion", 5002),
         "gg_recepcion": ("Recepcion y Gestion de Pacientes", 5003), "gg_fisios": ("Atencion Clinica Fisioterapeutas", 5004)}
for g, (ds, gid) in GDESC.items():
    mem = "\n".join(f"memberUid: {u}" for u in by_group[g])
    L.append(f"dn: cn={g},ou=Grupos_Seguridad,{B}\nobjectClass: posixGroup\ncn: {g}\ngidNumber: {gid}\n"
             f"description: {ds} ({len(by_group[g])} miembros)\n{mem}\n")
L.append(f"dn: cn=gg_admins_it,ou=Grupos_Seguridad,{B}\nobjectClass: posixGroup\ncn: gg_admins_it\ngidNumber: 5099\n"
         f"description: Administradores de sistemas (cuentas adm_)\n" + "\n".join(f"memberUid: {u[0]}" for u in ADMS) + "\n")
open(os.path.join(OUT, "01-rehabia-dit.ldif"), "w").write("\n".join(L))

# CSV auxiliar de comprobacion
import collections
print("empleados:", len(emps), dict(collections.Counter(e["rol"] for e in emps)))
print("salas:", len(salas), "pacientes:", len(pacientes), "citas:", len(citas), "evals:", len(evals),
      "planes:", len(planes), "sesiones:", len(ses_rows), "pautas:", len(pautas), "bonos:", len(bonos),
      "facturas:", len(facturas), "lineas:", len(lineas), "pagos:", len(pagos))
print({g: len(m) for g, m in by_group.items()})

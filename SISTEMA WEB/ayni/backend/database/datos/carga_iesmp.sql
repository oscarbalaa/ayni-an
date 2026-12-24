-- AYNI | IEP El Señor es mi Pastor | Nuevo Chimbote, Áncash
-- PostgreSQL 18 | Carga académica de 24 aulas y de 15 a 20 estudiantes por aula.
-- Corte: 21/12/2026. Estudiantes, horarios y asignaciones son sintéticos.
-- Los nombres del personal son ficticios; las asignaciones, simuladas. Los códigos AY-D
-- son identificadores internos y no corresponden a documentos de identidad.
-- Ejecutar con php artisan ayni:cargar-colegio (esquema recién migrado y vacío).
-- Si la base contiene registros, la carga se detiene. La transacción la abre el comando: todo o nada.
SET LOCAL TIME ZONE 'America/Lima';
SET LOCAL DateStyle TO 'ISO, YMD';

DO $carga$
DECLARE
    v_fecha_corte CONSTANT date := DATE '2026-12-21';
    v_acceso_inicial CONSTANT text := '$2y$10$baFVT3YH4YzRstkjxEakqOhv8yGPW3oFdEtWZYI4wOHJ94svUYRo.';
    v_tabla text;
    v_ocupada boolean;
    v_secuencia regclass;
    v_siguiente bigint;
BEGIN
    IF current_setting('server_version_num')::integer < 180000 THEN
        RAISE EXCEPTION 'Esta carga requiere PostgreSQL 18 o posterior.';
    END IF;
    LOCK TABLE
        rol, institucion, escala_literal, grado, seccion,
        tipo_evaluacion, tipo_incidencia, asignatura, modelo_ml, periodo_academico,
        persona, usuario, docente, personal_administrativo, subperiodo,
        aula, coordinacion, curso_aula, horario, estudiante,
        apoderado, matricula, sesion_clase, asistencia, evaluacion,
        entrega, nota_evaluacion, calificacion_periodo, incidencia, notificacion,
        prediccion_riesgo, factor_riesgo, recomendacion, alerta_estudiantil, historial_alerta,
        intervencion
    IN SHARE ROW EXCLUSIVE MODE;

    FOREACH v_tabla IN ARRAY ARRAY['rol','institucion','escala_literal','grado','seccion','tipo_evaluacion','tipo_incidencia','asignatura','modelo_ml','periodo_academico','persona','usuario','docente','personal_administrativo','subperiodo','aula','coordinacion','curso_aula','horario','estudiante','apoderado','matricula','sesion_clase','asistencia','evaluacion','entrega','nota_evaluacion','calificacion_periodo','incidencia','notificacion','prediccion_riesgo','factor_riesgo','recomendacion','alerta_estudiantil','historial_alerta','intervencion'] LOOP
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM %I)', v_tabla) INTO v_ocupada;
        IF v_ocupada THEN
            RAISE EXCEPTION 'La tabla % contiene registros. Ejecuta la carga en una base con el esquema vacío.', v_tabla;
        END IF;
    END LOOP;

    CREATE TEMPORARY TABLE ay_n (n integer PRIMARY KEY) ON COMMIT DROP;
    INSERT INTO ay_n (n) SELECT generate_series(0,79);

    INSERT INTO rol (id, codigo, nombre) VALUES
        (1,'ADMIN','Administrador'), (2,'DOCENTE','Docente'), (3,'ESTUDIANTE','Estudiante');
    INSERT INTO institucion (id, nombre, ugel, direccion, created_at, updated_at) VALUES
        (1,'IEP El Señor es mi Pastor','UGEL Santa','Nuevo Chimbote, Áncash','2024-02-01','2024-02-01');
    INSERT INTO escala_literal (codigo, descripcion, nota_minima, nota_maxima, orden) VALUES
        ('AD','Logro destacado',18,20,1), ('A','Logro esperado',14,17.99,2),
        ('B','En proceso',11,13.99,3), ('C','En inicio',0,10.99,4);
    INSERT INTO grado (id, nivel, numero, nombre, orden) VALUES
        (1,'PRIMARIA',1,'Primero',1),(2,'PRIMARIA',2,'Segundo',2),
        (3,'PRIMARIA',3,'Tercero',3),(4,'PRIMARIA',4,'Cuarto',4),
        (5,'PRIMARIA',5,'Quinto',5),(6,'PRIMARIA',6,'Sexto',6),
        (7,'SECUNDARIA',1,'Primero',7),(8,'SECUNDARIA',2,'Segundo',8),
        (9,'SECUNDARIA',3,'Tercero',9),(10,'SECUNDARIA',4,'Cuarto',10),
        (11,'SECUNDARIA',5,'Quinto',11);
    INSERT INTO seccion (id, nombre) VALUES (1,'A'),(2,'B'),(3,'C');
    INSERT INTO tipo_evaluacion (id,nombre) VALUES
        (1,'Práctica'),(2,'Proyecto'),(3,'Examen'),(4,'Semanal'),(5,'Parcial'),(6,'Simulacro');
    INSERT INTO tipo_incidencia (id,nombre,descripcion) VALUES
        (1,'Académica','Actividades que requieren regularización'),
        (2,'Puntualidad','Tardanzas reiteradas'),
        (3,'Convivencia','Situaciones observadas durante la jornada escolar');
    INSERT INTO asignatura (id,codigo,nombre,horas_semanales) VALUES
        (1,'MAT','Matemática',5),(2,'COM','Comunicación',5),(3,'CYT','Ciencia y Tecnología',5),
        (4,'PS','Personal Social',4),(5,'ING','Inglés',3),(6,'EF','Educación Física',2),
        (7,'ART','Arte y Cultura',2),(8,'ARI','Aritmética',3),(9,'ALG','Álgebra',3),
        (10,'GEO','Geometría',2),(11,'CCSS','Ciencias Sociales',3),
        (12,'DPCC','Desarrollo Personal, Ciudadanía y Cívica',2);
    INSERT INTO modelo_ml (id,nombre,version,algoritmo,activo) VALUES
        (1,'reglas','v0','Reglas por umbrales (Unidad 1)',TRUE),
        (2,'seguimiento_academico','2026.1','Umbrales sobre indicadores recientes',FALSE);

    -- Calendario de la carga. La última semana tiene corte al lunes 21 de diciembre.
    INSERT INTO periodo_academico (id,nombre,fecha_inicio,fecha_fin,estado,created_at,updated_at) VALUES
        (2024,'2024','2024-03-11','2024-12-20','CERRADO','2024-02-01','2024-12-20'),
        (2025,'2025','2025-03-10','2025-12-19','CERRADO','2025-02-01','2025-12-19'),
        (2026,'2026','2026-03-09','2026-12-23','EN_CURSO','2026-02-01','2026-03-09');

    CREATE TEMPORARY TABLE ay_nombres (
        n INT PRIMARY KEY, femenino VARCHAR(45) NOT NULL, masculino VARCHAR(45) NOT NULL
    ) ON COMMIT DROP;
    INSERT INTO ay_nombres VALUES
        (0,'Valeria','Mateo'),(1,'Camila','Diego'),(2,'Luciana','Thiago'),(3,'Mariana','Adrián'),
        (4,'Ximena','Sebastián'),(5,'Daniela','Nicolás'),(6,'Alejandra','Gabriel'),(7,'Gabriela','Matías'),
        (8,'Antonia','Joaquín'),(9,'Aitana','Lucas'),(10,'Isabella','Emiliano'),(11,'Alessandra','Bruno'),
        (12,'Renata','André'),(13,'Fátima','Iker'),(14,'Micaela','Cristóbal'),(15,'Nayeli','Alonso'),
        (16,'Danna','Álvaro'),(17,'Ariana','Leonardo'),(18,'Briana','Ángel'),(19,'Natalia','Samuel'),
        (20,'Milagros','Aarón'),(21,'Kiara','Álex'),(22,'Carolina','Franco'),(23,'Jazmín','Ítalo'),
        (24,'Adriana','Luis'),(25,'Ana','José'),(26,'María','Juan'),(27,'Paola','Carlos'),
        (28,'Elena','Marco'),(29,'Rocío','Jorge'),(30,'Carmen','Miguel'),(31,'Rosa','César'),
        (32,'Teresa','Víctor'),(33,'Patricia','Hugo'),(34,'Pilar','Raúl'),(35,'Diana','Javier'),
        (36,'Silvia','Edson'),(37,'Verónica','Martín'),(38,'Maribel','Sergio'),(39,'Miriam','Ricardo');
    CREATE TEMPORARY TABLE ay_apellidos (n INT PRIMARY KEY, apellido VARCHAR(40)) ON COMMIT DROP;
    INSERT INTO ay_apellidos VALUES
        (0,'Flores'),(1,'García'),(2,'Sánchez'),(3,'Torres'),(4,'Rodríguez'),(5,'Vásquez'),
        (6,'Huamán'),(7,'Quispe'),(8,'Rojas'),(9,'Mendoza'),(10,'Castillo'),(11,'Vega'),
        (12,'Ramos'),(13,'Reyes'),(14,'Salazar'),(15,'Díaz'),(16,'Paredes'),(17,'Gonzales'),
        (18,'Chávez'),(19,'Silva'),(20,'Cruz'),(21,'Lozano'),(22,'Morales'),(23,'Espinoza'),
        (24,'Aguilar'),(25,'Soto'),(26,'Medina'),(27,'Núñez'),(28,'Avalos'),(29,'Mejía'),
        (30,'Cáceres'),(31,'Zavaleta'),(32,'Valverde'),(33,'Mori'),(34,'Obregón'),(35,'Ríos'),
        (36,'Cueva'),(37,'Arteaga'),(38,'Villanueva'),(39,'Cabanillas'),(40,'Rosales'),(41,'Huerta'),
        (42,'León'),(43,'Miranda'),(44,'Arévalo'),(45,'Montoya'),(46,'Córdova'),(47,'Campos');

    CREATE TEMPORARY TABLE ay_aulas (
        n INT PRIMARY KEY, grado_id INT, seccion_id INT, tutor_id INT
    );
    INSERT INTO ay_aulas VALUES
        (1,1,1,1),(2,1,2,2),(3,2,1,3),(4,2,2,4),(5,3,1,5),(6,3,2,6),
        (7,4,1,7),(8,4,2,8),(9,5,1,9),(10,5,2,10),(11,6,1,11),(12,6,2,12),
        (13,7,1,13),(14,7,2,15),(15,7,3,17),(16,8,1,19),(17,8,2,21),(18,8,3,23),
        (19,9,1,14),(20,9,2,16),(21,10,1,18),(22,10,2,20),(23,11,1,22),(24,11,2,24);

    -- Primaria: un docente imparte todas las áreas de su aula.
    -- Secundaria: dos docentes por área, con varias secciones por docente.
    -- Nombres ficticios: los del archivo original pertenecían a personas reales.
    CREATE TEMPORARY TABLE ay_docentes (
        id INT PRIMARY KEY, nombres VARCHAR(100), apellidos VARCHAR(100), especialidad VARCHAR(100)
    ) ON COMMIT DROP;
    INSERT INTO ay_docentes (id,nombres,apellidos,especialidad) VALUES
        (1,'Elena','Paredes Luján','Educación primaria'),
        (2,'Tomás','Aguirre Rebaza','Educación primaria'),
        (3,'Hugo Martín','Salinas Cotos','Educación primaria'),
        (4,'Beatriz','Llanos Ibáñez','Educación primaria'),
        (5,'Norma','Quezada Pinillos','Educación primaria'),
        (6,'Rosa Linda','Távara Meza','Educación primaria'),
        (7,'Julia','Bermúdez Lara','Educación primaria'),
        (8,'Karina','Huamán Arce','Educación primaria'),
        (9,'Patricia','Reyna Olórtegui','Educación primaria'),
        (10,'Graciela','Montes Alfaro','Educación primaria'),
        (11,'Sonia','Cárdenas Ruiz','Educación primaria'),
        (12,'Diana','Escobar Tello','Educación primaria'),
        (13,'Raúl','Figueroa Marín','Aritmética'),
        (14,'Mónica','Barrera Loli','Aritmética'),
        (15,'Lucía','Zavaleta Prado','Álgebra'),
        (16,'Irene','Núñez Carranza','Álgebra'),
        (17,'Óscar Daniel','Meléndez Rivas','Geometría'),
        (18,'Teresa','Vilca Ponce','Geometría'),
        (19,'Gabriela','Osorio Lazo','Comunicación'),
        (20,'Ana Belén','Cisneros Vera','Comunicación'),
        (21,'Marcos','Gálvez Romero','Ciencia y Tecnología'),
        (22,'Nélida','Ticona Bravo','Ciencia y Tecnología'),
        (23,'Clara','Espinal Duarte','Ciencias Sociales'),
        (24,'Alonso','Portilla Reyes','Ciencias Sociales'),
        (25,'Verónica','Machuca León','Inglés'),
        (26,'Silvana','Cabrejos Ortiz','Inglés'),
        (27,'Édgar','Luna Pacheco','Educación Física'),
        (28,'Martha','Solano Vega','Educación Física'),
        (29,'Carolina','Arana Pizarro','Arte y Cultura'),
        (30,'Noelia','Cueto Salas','Arte y Cultura'),
        (31,'Fabián','Ocaña Rojas','Ciudadanía'),
        (32,'Liliam','Tapia Moreno','Ciudadanía');
    INSERT INTO persona (id,tipo_documento,numero_documento,nombres,apellidos,created_at,updated_at)
    SELECT d.id,'PASAPORTE',CONCAT('AY-D',lpad((d.id)::text, 5, '0')),
        d.nombres,d.apellidos,'2024-02-01','2024-02-01'
    FROM ay_docentes d;
    INSERT INTO persona (id,tipo_documento,numero_documento,nombres,apellidos,sexo,created_at,updated_at) VALUES
        (90,'PASAPORTE','AY-P00090','María Elena','Valverde Rosales','F','2024-02-01','2024-02-01'),
        (91,'PASAPORTE','AY-P00091','Jorge Luis','Soto Medina','M','2024-02-01','2024-02-01');
    INSERT INTO usuario (id,rol_id,username,password_hash,created_at,updated_at)
    SELECT id,2,lpad((id + 100)::text, 8, '0'),v_acceso_inicial,'2024-02-01','2024-02-01' FROM ay_docentes;
    INSERT INTO usuario (id,rol_id,username,password_hash,created_at,updated_at) VALUES
        (90,1,'admin.ayni',v_acceso_inicial,'2024-02-01','2024-02-01'),
        (91,1,'secretaria.ayni',v_acceso_inicial,'2024-02-01','2024-02-01');
    INSERT INTO docente (id,persona_id,usuario_id,titulo,especialidad,fecha_inicio_contrato)
    SELECT id,id,id,NULL,especialidad,'2024-02-01' FROM ay_docentes;
    INSERT INTO personal_administrativo (id,persona_id,usuario_id,cargo) VALUES
        (90,90,90,'Dirección académica'),(91,91,91,'Secretaría académica');

    INSERT INTO subperiodo
        (id,periodo_id,numero,nombre,fecha_inicio,fecha_fin,fecha_cierre_notas,estado,cerrado_en,cerrado_por)
    VALUES
        (20241,2024,1,'I Bimestre','2024-03-11','2024-05-10','2024-05-15','CERRADO','2024-05-15 18:00',90),
        (20242,2024,2,'II Bimestre','2024-05-13','2024-07-19','2024-07-24','CERRADO','2024-07-24 18:00',90),
        (20243,2024,3,'III Bimestre','2024-08-05','2024-10-11','2024-10-16','CERRADO','2024-10-16 18:00',90),
        (20244,2024,4,'IV Bimestre','2024-10-21','2024-12-20','2024-12-20','CERRADO','2024-12-20 18:00',90),
        (20251,2025,1,'I Bimestre','2025-03-10','2025-05-09','2025-05-14','CERRADO','2025-05-14 18:00',90),
        (20252,2025,2,'II Bimestre','2025-05-12','2025-07-18','2025-07-23','CERRADO','2025-07-23 18:00',90),
        (20253,2025,3,'III Bimestre','2025-08-04','2025-10-10','2025-10-15','CERRADO','2025-10-15 18:00',90),
        (20254,2025,4,'IV Bimestre','2025-10-20','2025-12-19','2025-12-19','CERRADO','2025-12-19 18:00',90),
        (20261,2026,1,'I Bimestre','2026-03-09','2026-05-08','2026-05-13','CERRADO','2026-05-13 18:00',90),
        (20262,2026,2,'II Bimestre','2026-05-11','2026-07-17','2026-07-22','CERRADO','2026-07-22 18:00',90),
        (20263,2026,3,'III Bimestre','2026-08-03','2026-10-09','2026-10-14','CERRADO','2026-10-14 18:00',90),
        (20264,2026,4,'IV Bimestre','2026-10-19','2026-12-22','2026-12-23','ABIERTO',NULL,NULL);

    INSERT INTO aula (id,periodo_id,grado_id,seccion_id,tutor_docente_id,capacidad,ambiente)
    SELECT p.id * 100 + a.n,p.id,a.grado_id,a.seccion_id,a.tutor_id,20,
        CONCAT('Aula ',lpad((a.n)::text, 2, '0'))
    FROM periodo_academico p CROSS JOIN ay_aulas a;
    INSERT INTO coordinacion (docente_id,periodo_id,ambito,nivel,created_at,updated_at)
    SELECT 1,id,'NIVEL','PRIMARIA',fecha_inicio,fecha_inicio FROM periodo_academico
    UNION ALL
    SELECT 13,id,'NIVEL','SECUNDARIA',fecha_inicio,fecha_inicio FROM periodo_academico;

    CREATE TEMPORARY TABLE ay_malla (
        nivel CHAR(1), dia INT, bloque INT, asignatura_id INT, especialista INT,
        PRIMARY KEY(nivel,dia,bloque)
    ) ON COMMIT DROP;
    INSERT INTO ay_malla VALUES
        ('P',1,0,1,0),('P',1,1,2,0),('P',1,2,3,0),('P',1,3,4,0),('P',1,4,5,0),('P',1,5,6,0),
        ('P',2,0,2,0),('P',2,1,1,0),('P',2,2,3,0),('P',2,3,4,0),('P',2,4,7,0),
        ('P',3,0,1,0),('P',3,1,2,0),('P',3,2,3,0),('P',3,3,4,0),('P',3,4,5,0),
        ('P',4,0,2,0),('P',4,1,1,0),('P',4,2,3,0),('P',4,3,4,0),('P',4,4,6,0),
        ('P',5,0,1,0),('P',5,1,2,0),('P',5,2,3,0),('P',5,3,5,0),('P',5,4,7,0),
        ('S',1,0,8,13),('S',1,1,9,15),('S',1,2,2,19),('S',1,3,3,21),('S',1,4,11,23),('S',1,5,5,25),
        ('S',2,0,10,17),('S',2,1,2,19),('S',2,2,3,21),('S',2,3,12,31),('S',2,4,6,27),('S',2,5,7,29),
        ('S',3,0,8,13),('S',3,1,9,15),('S',3,2,2,19),('S',3,3,3,21),('S',3,4,11,23),('S',3,5,5,25),
        ('S',4,0,10,17),('S',4,1,8,13),('S',4,2,2,19),('S',4,3,3,21),('S',4,4,6,27),('S',4,5,7,29),
        ('S',5,0,9,15),('S',5,1,2,19),('S',5,2,3,21),('S',5,3,11,23),('S',5,4,5,25),('S',5,5,12,31);
    INSERT INTO curso_aula (id,aula_id,asignatura_id,docente_id)
    SELECT DISTINCT a.id*20+m.asignatura_id,a.id,m.asignatura_id,
        (CASE WHEN m.especialista=0 THEN a.tutor_docente_id ELSE m.especialista+(MOD(MOD(a.id,100)-1,12)/6) END)
    FROM aula a JOIN ay_malla m ON m.nivel = (CASE WHEN a.grado_id<=6 THEN 'P' ELSE 'S' END);
    INSERT INTO horario (curso_aula_id,dia_semana,hora_inicio,hora_fin,ambiente)
    SELECT c.id,m.dia,
        ((ARRAY['08:00', '08:50', '09:40', '10:50', '11:40', '12:30'])[(1+MOD(m.bloque+MOD(a.id,100)-1,6))::int])::time,
        ((ARRAY['08:50', '09:40', '10:30', '11:40', '12:30', '13:20'])[(1+MOD(m.bloque+MOD(a.id,100)-1,6))::int])::time,
        a.ambiente
    FROM curso_aula c JOIN aula a ON a.id=c.aula_id
    JOIN ay_malla m ON m.asignatura_id=c.asignatura_id AND m.nivel=(CASE WHEN a.grado_id<=6 THEN 'P' ELSE 'S' END);

    -- La matrícula avanza con el mismo código. Hay incorporaciones en 1.º de
    -- secundaria y traslados al pasar de tres a dos secciones en 3.º.
    CREATE TEMPORARY TABLE ay_cohortes (anio INT, grado INT, alumnos INT, primer_numero INT) ON COMMIT DROP;
    INSERT INTO ay_cohortes VALUES
        (2024,1,36,1),(2024,2,34,1),(2024,3,37,1),(2024,4,38,1),(2024,5,35,1),
        (2024,6,38,1),(2024,7,52,1),(2024,8,53,1),(2024,9,37,1),(2024,10,36,1),(2024,11,35,1),
        (2025,1,38,1),(2025,7,14,61),(2026,1,36,1),(2026,7,16,61);
    CREATE TEMPORARY TABLE ay_alumnos ON COMMIT DROP AS
    SELECT (c.anio-2023)*10000+c.grado*100+c.primer_numero+n.n AS id,
        c.anio,c.grado,c.primer_numero+n.n AS numero,
        crc32(convert_to(CONCAT(c.anio,'/',c.grado,'/',c.primer_numero+n.n), 'UTF8')) AS semilla
    FROM ay_cohortes c JOIN ay_n n ON n.n<c.alumnos;

    INSERT INTO persona (id,tipo_documento,numero_documento,nombres,apellidos,fecha_nacimiento,sexo,created_at,updated_at)
    SELECT al.id,'PASAPORTE',CONCAT('AY-E',al.id),
        (CASE WHEN al.semilla%2=0 THEN nm.femenino ELSE nm.masculino END),ap.apellido,
        (((CONCAT(al.anio-al.grado-6,'-04-01'))::date)::date + ((crc32(convert_to(CONCAT('nac:',al.id), 'UTF8'))%365))::int),
        (CASE WHEN al.semilla%2=0 THEN 'F' ELSE 'M' END),(CONCAT(al.anio,'-02-15'))::date,
        (CONCAT(al.anio,'-02-15'))::date
    FROM ay_alumnos al JOIN ay_nombres nm ON nm.n=al.semilla%24
    JOIN ay_apellidos ap ON ap.n=crc32(convert_to(CONCAT('ap1:',al.id), 'UTF8'))%48;
    UPDATE persona p SET apellidos=CONCAT(p.apellidos,' ',ap.apellido)
    FROM ay_apellidos ap WHERE p.id>10000 AND ap.n=crc32(convert_to(CONCAT('ap2:',p.id), 'UTF8'))%48;
    UPDATE persona p SET nombres=CONCAT(p.nombres,' ',(CASE WHEN p.sexo='F' THEN nm.femenino ELSE nm.masculino END))
    FROM ay_nombres nm
    WHERE p.id>10000 AND p.id%3=0 AND p.nombres<>(CASE WHEN p.sexo='F' THEN nm.femenino ELSE nm.masculino END)
        AND nm.n=crc32(convert_to(CONCAT('nombre2:',p.id), 'UTF8'))%24;
    UPDATE persona SET nombres='Valeria Luciana',apellidos='Vega Huerta',sexo='F' WHERE id=10701;
    UPDATE persona SET nombres='Diego Matías',apellidos='Ramos León',sexo='M' WHERE id=10702;
    UPDATE persona SET nombres='Camila Renata',apellidos='Salazar Morales',sexo='F' WHERE id=10703;
    UPDATE persona SET nombres='Joaquín Gabriel',apellidos='Paredes Ríos',sexo='M' WHERE id=10704;
    UPDATE persona SET nombres='Mariana Fátima',apellidos='Campos Valverde',sexo='F' WHERE id=10705;
    UPDATE persona SET nombres='Adrián Alonso',apellidos='Mendoza Cueva',sexo='M' WHERE id=10706;

    INSERT INTO usuario (id,rol_id,username,password_hash,estado,created_at,updated_at)
    SELECT al.id,3,CONCAT('E-',al.anio,'-',al.grado*100+al.numero),v_acceso_inicial,
        (CASE WHEN al.grado+2026-al.anio>11 OR (al.anio=2024 AND
            ((al.grado=8 AND al.numero>38) OR (al.grado=7 AND al.numero>37))) THEN 'INACTIVO' ELSE 'ACTIVO' END),p.created_at,p.updated_at
    FROM ay_alumnos al JOIN persona p ON p.id=al.id;
    INSERT INTO estudiante (id,persona_id,usuario_id,codigo,fecha_ingreso,estado,origen)
    SELECT al.id,al.id,al.id,u.username,pa.fecha_inicio,
        CASE WHEN al.grado+2026-al.anio>11 THEN 'EGRESADO'
             WHEN u.estado='INACTIVO' THEN 'TRASLADADO' ELSE 'ACTIVO' END,'EXCEL'
    FROM ay_alumnos al JOIN usuario u ON u.id=al.id JOIN periodo_academico pa ON pa.id=al.anio;

    INSERT INTO apoderado (estudiante_id,nombres,parentesco,es_principal)
    SELECT p.id,
        CONCAT((CASE WHEN p.id%5=0 THEN nm.masculino ELSE nm.femenino END),' ',
            (CASE WHEN p.id%5=0 THEN split_part(p.apellidos, ' ', 1) ELSE split_part(p.apellidos, ' ', -1) END),' ',ap.apellido),
        (CASE WHEN p.id%5=0 THEN 'Padre' ELSE 'Madre' END),TRUE
    FROM persona p JOIN ay_nombres nm ON nm.n=24+crc32(convert_to(CONCAT('apo:',p.id), 'UTF8'))%16
    JOIN ay_apellidos ap ON ap.n=crc32(convert_to(CONCAT('apo-ap:',p.id), 'UTF8'))%48
    WHERE p.id>10000;
    INSERT INTO apoderado (estudiante_id,nombres,parentesco,es_principal)
    SELECT p.id,CONCAT(nm.masculino,' ',split_part(p.apellidos, ' ', 1),' ',ap.apellido),'Padre',FALSE
    FROM persona p JOIN ay_nombres nm ON nm.n=24+crc32(convert_to(CONCAT('apo2:',p.id), 'UTF8'))%16
    JOIN ay_apellidos ap ON ap.n=crc32(convert_to(CONCAT('apo2-ap:',p.id), 'UTF8'))%48
    WHERE p.id>10000 AND p.id%4=0 AND p.id%5<>0;

    CREATE TEMPORARY TABLE ay_asignaciones ON COMMIT DROP AS
    SELECT p.id AS anio, al.id AS estudiante_id, al.grado+p.id-al.anio AS grado_id,
        ROW_NUMBER() OVER (PARTITION BY p.id,al.grado+p.id-al.anio ORDER BY al.id) AS posicion
    FROM ay_alumnos al JOIN periodo_academico p ON p.id>=al.anio AND al.grado+p.id-al.anio<=11
    WHERE NOT (
        (p.id>=2025 AND al.anio=2024 AND al.grado=8 AND al.numero>38)
        OR (p.id>=2026 AND al.anio=2024 AND al.grado=7 AND al.numero>37)
    );
    INSERT INTO matricula (id,estudiante_id,aula_id,periodo_id,fecha,registrado_por,created_at,updated_at)
    SELECT (a.anio-2023)*100000+a.estudiante_id,a.estudiante_id,au.id,a.anio,p.fecha_inicio,
        91,((p.fecha_inicio)::date - ((a.posicion%12+3))::int),p.fecha_inicio
    FROM ay_asignaciones a JOIN periodo_academico p ON p.id=a.anio
    JOIN aula au ON au.periodo_id=a.anio AND au.grado_id=a.grado_id
        AND au.seccion_id=1+MOD(a.posicion-1,(CASE WHEN a.grado_id IN (7,8) THEN 3 ELSE 2 END));

    -- Lunes a viernes, con recesos entre bimestres y feriados de referencia.
    CREATE TEMPORARY TABLE ay_dias ON COMMIT DROP AS
    SELECT b.id AS subperiodo_id,b.numero AS bimestre,
        ((b.fecha_inicio)::date + (n.n)::int) AS fecha,1+(n.n/7) AS semana,
        1+MOD(n.n,7) AS dia
    FROM subperiodo b JOIN ay_n n ON n.n<=((LEAST(b.fecha_fin,v_fecha_corte))::date - (b.fecha_inicio)::date)
    WHERE MOD(n.n,7)<5 AND to_char(((b.fecha_inicio)::date + (n.n)::int), 'MM-DD')
        NOT IN ('05-01','06-07','06-29','07-23','08-06','08-30','10-08','11-01','12-08','12-09')
        AND ((b.fecha_inicio)::date + (n.n)::int) NOT IN
        ('2024-03-28','2024-03-29','2025-04-17','2025-04-18','2026-04-02','2026-04-03');

    CREATE INDEX ON ay_dias (subperiodo_id, fecha);

    INSERT INTO sesion_clase (curso_aula_id,subperiodo_id,fecha,tema,estado,registrado_por,created_at,updated_at)
    SELECT c.id,d.subperiodo_id,d.fecha,
        CONCAT(a.nombre,' · ',(ARRAY['Análisis de ejemplos', 'Resolución guiada', 'Trabajo en equipos', 'Práctica de aplicación', 'Revisión de actividades', 'Retroalimentación'])[(1+MOD(d.semana+d.dia+a.id,6))::int]),
        'DEFINITIVO',doc.usuario_id,((d.fecha)::date + (h.hora_fin)::time),((d.fecha)::date + (h.hora_fin)::time)
    FROM ay_dias d JOIN subperiodo b ON b.id=d.subperiodo_id
    JOIN aula au ON au.periodo_id=b.periodo_id JOIN curso_aula c ON c.aula_id=au.id
    JOIN asignatura a ON a.id=c.asignatura_id JOIN docente doc ON doc.id=c.docente_id
    JOIN horario h ON h.curso_aula_id=c.id AND h.dia_semana=d.dia
    ORDER BY d.fecha,c.id;

    CREATE TEMPORARY TABLE ay_perfil ON COMMIT DROP AS
    SELECT m.id AS matricula_id,m.estudiante_id,b.id AS subperiodo_id,b.numero AS bimestre,
        CASE
          WHEN m.estudiante_id IN (10701,10702,10703,10704,10705,10706)
              THEN m.estudiante_id-10700
          WHEN al.semilla%100<5 THEN 1 WHEN al.semilla%100<10 THEN 2
          WHEN al.semilla%100<14 THEN 3 WHEN al.semilla%100<18 THEN 4
          WHEN al.semilla%100<49 THEN 5 WHEN al.semilla%100<67 THEN 6
          ELSE 7
        END AS trayectoria,
        (CASE WHEN m.estudiante_id BETWEEN 10701 AND 10706 THEN 4 ELSE 1+crc32(convert_to(CONCAT('cambio:',m.id), 'UTF8'))%4 END) AS bimestre_objetivo,
        (m.estudiante_id=10703 AND m.periodo_id=2026)
            OR (m.estudiante_id<>10703 AND m.periodo_id=2024+crc32(convert_to(CONCAT('episodio:',m.estudiante_id), 'UTF8'))%3)
            AS persistente_este_anio,
        (crc32(convert_to(CONCAT('base:',m.estudiante_id), 'UTF8'))%501-250.0)/100 AS aptitud,
        (crc32(convert_to(CONCAT('anio:',m.id), 'UTF8'))%221-110.0)/100 AS variacion,
        m.periodo_id
    FROM matricula m JOIN ay_alumnos al ON al.id=m.estudiante_id
    JOIN subperiodo b ON b.periodo_id=m.periodo_id;
    CREATE INDEX ON ay_perfil (matricula_id, subperiodo_id);

    CREATE TEMPORARY TABLE ay_presencia ON COMMIT DROP AS
    SELECT prob.matricula_id,prob.subperiodo_id,prob.fecha,
        CASE WHEN prob.valor < prob.faltas THEN 'F'
             WHEN prob.valor < prob.faltas+2 THEN 'J'
             WHEN prob.valor < prob.faltas+prob.tardanzas+2 THEN 'T'
             ELSE 'P' END AS estado
    FROM (
        SELECT f.matricula_id,d.subperiodo_id,d.fecha,
            CASE WHEN f.estudiante_id=10704 AND d.subperiodo_id=20264 AND d.semana>=8
                 THEN (CASE WHEN MOD(((d.fecha)::date - ('2026-12-07')::date),3)=0 THEN 8 ELSE 85 END)
                 ELSE crc32(convert_to(CONCAT('as:',f.estudiante_id,':',d.fecha), 'UTF8'))%100 END AS valor,
            CASE
                WHEN f.trayectoria=1 AND f.bimestre=f.bimestre_objetivo THEN (CASE WHEN d.semana<=3 THEN 28 ELSE (CASE WHEN d.semana<=5 THEN 11 ELSE 1 END) END)
                WHEN f.trayectoria=2 AND f.bimestre=f.bimestre_objetivo THEN (CASE WHEN d.semana<=5 THEN 2 ELSE 35 END)
                WHEN f.trayectoria=3 AND f.persistente_este_anio THEN 17+MOD(f.estudiante_id,9)
                WHEN f.trayectoria=4 AND f.bimestre IN (1,3) THEN 26
                WHEN f.trayectoria=4 AND f.bimestre=4 THEN (CASE WHEN d.semana<7 THEN 3 ELSE 25 END)
                WHEN f.estudiante_id=10706 AND f.bimestre=4 THEN (CASE WHEN d.semana<=6 THEN 24 ELSE 2 END)
                WHEN f.trayectoria=7 THEN 3+MOD(f.estudiante_id,5)
                ELSE 1+MOD(f.estudiante_id,4)
            END AS faltas,
            (CASE WHEN f.trayectoria IN (3,7) THEN 7 ELSE 3 END) AS tardanzas
        FROM ay_perfil f JOIN ay_dias d ON d.subperiodo_id=f.subperiodo_id
    ) AS prob;
    CREATE INDEX ON ay_presencia (matricula_id, fecha);

    INSERT INTO asistencia (sesion_clase_id,matricula_id,estado,observacion,registrado_por,created_at,updated_at)
    SELECT s.id,m.id,p.estado,(CASE WHEN p.estado='J' THEN 'Inasistencia justificada por el apoderado.' ELSE NULL END),
        s.registrado_por,s.created_at,s.updated_at
    FROM sesion_clase s JOIN curso_aula c ON c.id=s.curso_aula_id
    JOIN matricula m ON m.aula_id=c.aula_id
    JOIN ay_presencia p ON p.matricula_id=m.id AND p.fecha=s.fecha AND p.subperiodo_id=s.subperiodo_id;

    -- Las evaluaciones de 4.º y 5.º incluyen simulacros por área. El esquema
    -- registra puntajes por evaluación, con su equivalente calculable sobre 20.
    CREATE TEMPORARY TABLE ay_evaluaciones ON COMMIT DROP AS
    SELECT a.curso_aula_id*100+a.bimestre*20+a.semana AS id,a.*,
        (CASE WHEN a.simulacro THEN 4 ELSE CASE a.semana WHEN 2 THEN 1 WHEN 4 THEN 2 WHEN 6 THEN 5 ELSE 3 END END) AS tipo_id,
        NOT (a.simulacro OR a.semana IN (6,8)) AS requiere,
        CASE WHEN a.simulacro THEN (ARRAY[40, 50, 60, 80])[(1+a.asignatura_id%4)::int]+0
             WHEN a.semana=8 THEN 50 WHEN a.semana=4 THEN 30 ELSE 20 END AS maximo,
        (CASE WHEN a.simulacro THEN 1 ELSE CASE a.semana WHEN 4 THEN 3 WHEN 8 THEN 4 ELSE 2 END END) AS peso
    FROM (
        SELECT c.id AS curso_aula_id,b.id AS subperiodo_id,b.numero AS bimestre,d.semana,
            c.asignatura_id,doc.usuario_id AS docente_usuario,
            (au.grado_id>=10 AND c.asignatura_id IN (2,3,8,9,10,11)) AS simulacro,
            CAST(((b.fecha_inicio)::date + ((d.semana-1)*7)::int) AS DATE) AS asignacion,
            MAX(s.fecha) AS limite,b.fecha_cierre_notas AS cierre
        FROM sesion_clase s JOIN curso_aula c ON c.id=s.curso_aula_id
        JOIN aula au ON au.id=c.aula_id JOIN docente doc ON doc.id=c.docente_id
        JOIN subperiodo b ON b.id=s.subperiodo_id
        JOIN ay_dias d ON d.subperiodo_id=b.id AND d.fecha=s.fecha
        WHERE d.semana IN (2,4,6,8) OR
            (d.semana BETWEEN 1 AND 10 AND au.grado_id>=10 AND c.asignatura_id IN (2,3,8,9,10,11))
        GROUP BY c.id,b.id,b.numero,d.semana,c.asignatura_id,doc.usuario_id,
            au.grado_id,b.fecha_inicio,b.fecha_cierre_notas
        HAVING COUNT(*)>=2 OR (
            NOT (au.grado_id>=10 AND c.asignatura_id IN (2,3,8,9,10,11)) AND COUNT(*)>=1
        )
    ) AS a;
    CREATE INDEX ON ay_evaluaciones (curso_aula_id, subperiodo_id);

    INSERT INTO evaluacion
        (id,curso_aula_id,subperiodo_id,tipo_evaluacion_id,titulo,indicaciones,fecha_asignacion,
         fecha_limite,peso,requiere_entrega,estado,puntaje_maximo,creado_por,created_at,updated_at)
    SELECT e.id,e.curso_aula_id,e.subperiodo_id,e.tipo_id,
        CONCAT(CASE e.tipo_id WHEN 4 THEN 'Simulacro de admisión' WHEN 1 THEN 'Práctica aplicada'
            WHEN 2 THEN 'Proyecto de aplicación' WHEN 5 THEN 'Evaluación parcial' ELSE 'Evaluación bimestral' END,
            ' de ',a.nombre,' · semana ',e.semana),
        CASE e.tipo_id WHEN 4 THEN 'Resolver el bloque cronometrado y registrar el puntaje obtenido en el área.'
            WHEN 2 THEN 'Presentar el desarrollo, la evidencia y una breve conclusión.'
            WHEN 1 THEN 'Resolver los ejercicios de la guía y explicar el procedimiento.'
            ELSE 'Desarrollar en aula las actividades de la unidad.' END,
        e.asignacion,e.limite,e.peso,e.requiere,'PUBLICADA',e.maximo,e.docente_usuario,
        ((e.asignacion)::date + ('08:00')::time),((e.asignacion)::date + ('08:00')::time)
    FROM ay_evaluaciones e JOIN asignatura a ON a.id=e.asignatura_id;

    CREATE TEMPORARY TABLE ay_resultados ON COMMIT DROP AS
    SELECT x.evaluacion_id,x.matricula_id,x.docente_usuario,x.limite,x.registro,x.requiere,
        CASE WHEN x.estado='NO_ENTREGADO' THEN NULL
             ELSE ROUND(LEAST(20,GREATEST(0,x.nota20-(CASE WHEN x.estado='TARDIO' THEN 0.5 ELSE 0 END)))*x.maximo/20,2)
        END AS nota, x.estado
    FROM (
        SELECT e.id AS evaluacion_id,m.id AS matricula_id,e.docente_usuario,e.limite,e.requiere,e.maximo,
            LEAST(((e.limite)::date + (2)::int),e.cierre,v_fecha_corte) AS registro,
            CASE
                WHEN NOT e.requiere THEN 'ENTREGADO'
                WHEN crc32(convert_to(CONCAT('sin:',m.id,':',e.id), 'UTF8'))%100 < CASE
                    WHEN f.trayectoria=1 AND f.bimestre=f.bimestre_objetivo AND e.semana<=4 THEN 32
                    WHEN f.trayectoria=2 AND f.bimestre=f.bimestre_objetivo AND e.semana>=6 THEN 32
                    WHEN f.trayectoria=3 AND f.persistente_este_anio THEN 20
                    WHEN f.trayectoria=4 AND (f.bimestre IN (1,3) OR (f.bimestre=4 AND e.semana>=7)) THEN 25
                    WHEN f.trayectoria=7 THEN 7 ELSE 2 END THEN 'NO_ENTREGADO'
                WHEN e.limite<LEAST(e.cierre,v_fecha_corte) AND crc32(convert_to(CONCAT('tar:',m.id,':',e.id), 'UTF8'))%100
                    < (CASE WHEN f.trayectoria IN (3,7) THEN 16 ELSE 7 END) THEN 'TARDIO'
                ELSE 'ENTREGADO'
            END AS estado,
            CASE
                WHEN f.trayectoria=1 AND f.bimestre=f.bimestre_objetivo THEN
                    CASE WHEN e.semana<=3 THEN 8.5 WHEN e.semana<=5 THEN 12.0 ELSE 16.4 END
                WHEN f.trayectoria=1 AND f.bimestre=3 THEN 11.8
                WHEN f.trayectoria=2 AND f.bimestre=f.bimestre_objetivo THEN (CASE WHEN e.semana<=5 THEN 15.1 ELSE 8.8 END)
                WHEN f.trayectoria=3 AND f.persistente_este_anio THEN 9.4+(e.semana-4)*0.08
                WHEN f.trayectoria=3 THEN 13.7
                WHEN f.trayectoria=4 AND f.bimestre IN (1,3) THEN 9.7
                WHEN f.trayectoria=4 AND f.bimestre=4 THEN (CASE WHEN e.semana<7 THEN 14.8 ELSE 8.8 END)
                WHEN f.trayectoria=6 THEN 16.8
                WHEN f.trayectoria=7 THEN 13.6+(e.semana-4)*((m.estudiante_id%7)-3.0)/20
                ELSE 14.9
            END
            + (CASE WHEN m.estudiante_id BETWEEN 10701 AND 10706 THEN 0 ELSE f.aptitud END)
            + f.variacion
            + (crc32(convert_to(CONCAT('afinidad:',m.estudiante_id,':',e.asignatura_id), 'UTF8'))%301-150.0)/100
            + (crc32(convert_to(CONCAT('nota:',m.id,':',e.id), 'UTF8'))%451-225.0)/100 AS nota20
        FROM ay_evaluaciones e JOIN curso_aula c ON c.id=e.curso_aula_id
        JOIN matricula m ON m.aula_id=c.aula_id
        JOIN ay_perfil f ON f.matricula_id=m.id AND f.subperiodo_id=e.subperiodo_id
    ) AS x;

    INSERT INTO entrega (evaluacion_id,matricula_id,estado,entregada_en,es_tardia,created_at,updated_at)
    SELECT r.evaluacion_id,r.matricula_id,'ENTREGADA',
        (((CASE WHEN r.estado='TARDIO' THEN ((r.limite)::date + (1)::int) ELSE r.limite END))::date + ('17:00')::time),
        r.estado='TARDIO',
        (((CASE WHEN r.estado='TARDIO' THEN ((r.limite)::date + (1)::int) ELSE r.limite END))::date + ('17:00')::time),
        (((CASE WHEN r.estado='TARDIO' THEN ((r.limite)::date + (1)::int) ELSE r.limite END))::date + ('17:00')::time)
    FROM ay_resultados r WHERE r.requiere AND r.estado IN ('ENTREGADO','TARDIO');
    INSERT INTO nota_evaluacion
        (evaluacion_id,matricula_id,nota,estado_entrega,observacion,registrado_por,created_at,updated_at)
    SELECT r.evaluacion_id,r.matricula_id,r.nota,r.estado,
        CASE r.estado WHEN 'TARDIO' THEN 'Actividad entregada fuera del plazo.'
            WHEN 'NO_ENTREGADO' THEN 'Actividad pendiente de regularización.' ELSE NULL END,
        r.docente_usuario,((r.registro)::date + ('17:30')::time),((r.registro)::date + ('17:30')::time)
    FROM ay_resultados r;
    INSERT INTO calificacion_periodo
        (matricula_id,curso_aula_id,subperiodo_id,promedio,estado,publicado_en,publicado_por,cerrado_en,created_at,updated_at)
    SELECT n.matricula_id,e.curso_aula_id,b.id,
        ROUND(SUM(COALESCE(n.nota,0)*20/e.puntaje_maximo*e.peso)/SUM(e.peso),1),
        (CASE WHEN b.estado='CERRADO' THEN 'CERRADA' ELSE 'BORRADOR' END),
        (CASE WHEN b.estado='CERRADO' THEN ((b.fecha_cierre_notas)::date + ('17:45')::time) ELSE NULL END),
        (CASE WHEN b.estado='CERRADO' THEN c.docente_id ELSE NULL END),b.cerrado_en,
        COALESCE(b.cerrado_en,((v_fecha_corte)::date + ('19:00')::time)),
        COALESCE(b.cerrado_en,((v_fecha_corte)::date + ('19:00')::time))
    FROM nota_evaluacion n JOIN evaluacion e ON e.id=n.evaluacion_id
    JOIN curso_aula c ON c.id=e.curso_aula_id JOIN subperiodo b ON b.id=e.subperiodo_id
    GROUP BY n.matricula_id,e.curso_aula_id,b.id,b.estado,b.fecha_cierre_notas,c.docente_id,b.cerrado_en;

    INSERT INTO incidencia
        (matricula_id,tipo_incidencia_id,registrado_por,fecha,gravedad,descripcion,created_at,updated_at)
    SELECT p.matricula_id,(CASE WHEN p.estado='T' THEN 2 ELSE 1 END),a.tutor_docente_id,p.fecha,
        CASE WHEN p.estado='F' AND f.trayectoria=3 AND f.persistente_este_anio
                AND crc32(convert_to(CONCAT('prioridad:',p.matricula_id,':',p.fecha), 'UTF8'))%11=0 THEN 'GRAVE'
            WHEN p.estado='F' AND f.trayectoria IN (2,3,4) THEN 'MODERADA'
            ELSE 'LEVE' END,
        CASE p.estado WHEN 'T' THEN 'Se recordó el horario de ingreso y se acordó revisar la puntualidad.'
          ELSE 'Se registró una inasistencia sin justificar y se programó la regularización de actividades.' END,
        ((p.fecha)::date + ('15:30')::time),((p.fecha)::date + ('15:30')::time)
    FROM ay_presencia p JOIN ay_perfil f ON f.matricula_id=p.matricula_id AND f.subperiodo_id=p.subperiodo_id
    JOIN matricula m ON m.id=p.matricula_id JOIN aula a ON a.id=m.aula_id
    WHERE p.estado IN ('F','T')
        AND crc32(convert_to(CONCAT('inc:',p.matricula_id,':',p.fecha), 'UTF8'))%100 < (CASE WHEN f.trayectoria IN (1,2,3,4) THEN 13 ELSE 3 END);

    INSERT INTO notificacion (usuario_id,tipo,titulo,mensaje,enlace,leida_en,created_at)
    SELECT m.estudiante_id,'NOTA_PUBLICADA','Notas cerradas',
        CONCAT('Ya puedes consultar tus promedios finales del ',b.nombre,'.'),
        CONCAT('/estudiante/notas?bimestre=',b.id),
        (CASE WHEN MOD(m.estudiante_id+b.id,4)=0 THEN NULL ELSE (b.cerrado_en + (2)::int * INTERVAL '1 day') END),
        b.cerrado_en
    FROM matricula m JOIN subperiodo b ON b.periodo_id=m.periodo_id AND b.estado='CERRADO';

    -- Cortes históricos para que la ficha 360° muestre la evolución.
    -- Los niveles se calculan con el desempeño reciente. La proporción almacenada
    -- es un puntaje de las reglas y no una probabilidad calibrada de un modelo.
    CREATE TEMPORARY TABLE ay_cortes ON COMMIT DROP AS
    SELECT d.subperiodo_id,d.semana,MAX(d.fecha) AS fecha
    FROM ay_dias d WHERE d.semana IN (3,5,7,8,9,10)
    GROUP BY d.subperiodo_id,d.semana;
    CREATE INDEX ON ay_cortes (subperiodo_id, fecha);

    CREATE TEMPORARY TABLE ay_ind_asistencia ON COMMIT DROP AS
    SELECT p.matricula_id,p.subperiodo_id,cc.fecha,
        COUNT(*) AS clases,COUNT(*) FILTER (WHERE p.estado='F') AS faltas,
        ROUND(100*AVG((p.estado<>'F')::int),1) AS asistencia
    FROM ay_presencia p JOIN ay_cortes cc ON cc.subperiodo_id=p.subperiodo_id
        AND p.fecha BETWEEN ((cc.fecha)::date - (20)::int) AND cc.fecha
    GROUP BY p.matricula_id,p.subperiodo_id,cc.fecha;
    CREATE TEMPORARY TABLE ay_ind_notas ON COMMIT DROP AS
    SELECT n.matricula_id,e.subperiodo_id,cc.fecha,
        ROUND(AVG(n.nota*20/e.puntaje_maximo),1) AS promedio,
        COUNT(*) FILTER (WHERE n.estado_entrega='NO_ENTREGADO') AS pendientes
    FROM nota_evaluacion n JOIN evaluacion e ON e.id=n.evaluacion_id
    JOIN ay_cortes cc ON cc.subperiodo_id=e.subperiodo_id
        AND e.fecha_limite BETWEEN ((cc.fecha)::date - (24)::int) AND cc.fecha
        AND n.created_at<(((cc.fecha)::date + (1)::int))::timestamp
    GROUP BY n.matricula_id,e.subperiodo_id,cc.fecha;
    CREATE INDEX ON ay_ind_asistencia (matricula_id, subperiodo_id, fecha);
    CREATE INDEX ON ay_ind_notas (matricula_id, subperiodo_id, fecha);

    CREATE TEMPORARY TABLE ay_senales ON COMMIT DROP AS
    SELECT k.matricula_id*1000+k.subperiodo_id%100*10+k.orden AS id,k.*,
        CASE
            WHEN (k.asistencia<85 AND k.faltas>=3) OR k.promedio<11 OR (k.promedio<12 AND k.pendientes>=3) THEN 'ALTO'
            WHEN k.asistencia<90 OR k.promedio<12 OR k.pendientes>=3 THEN 'MEDIO'
            ELSE 'BAJO'
        END AS nivel
    FROM (
        SELECT m.id AS matricula_id,c.subperiodo_id,c.fecha,
            ROW_NUMBER() OVER (PARTITION BY m.id,c.subperiodo_id ORDER BY c.fecha) AS orden,
            ar.clases,ar.faltas,ar.asistencia,ac.promedio,ac.pendientes
        FROM ay_cortes c JOIN subperiodo b ON b.id=c.subperiodo_id
        JOIN matricula m ON m.periodo_id=b.periodo_id
        JOIN ay_ind_asistencia ar ON ar.matricula_id=m.id AND ar.subperiodo_id=c.subperiodo_id AND ar.fecha=c.fecha
        JOIN ay_ind_notas ac ON ac.matricula_id=m.id AND ac.subperiodo_id=c.subperiodo_id AND ac.fecha=c.fecha
    ) AS k;

    INSERT INTO prediccion_riesgo
        (id,matricula_id,subperiodo_id,modelo_id,fecha,probabilidad,nivel_riesgo,features,resumen_texto)
    SELECT id,matricula_id,subperiodo_id,2,((fecha)::date + ('20:00')::time),
        CASE nivel WHEN 'ALTO' THEN (CASE WHEN promedio<10 OR asistencia<78 THEN 0.95 ELSE 0.75 END)
            WHEN 'MEDIO' THEN 0.40 ELSE 0.10 END,
        nivel,jsonb_build_object('clases', clases, 'faltas', faltas, 'asistencia', asistencia, 'promedio', promedio, 'pendientes', pendientes),
        CONCAT('Asistencia reciente ',asistencia,' % (',faltas,' faltas en ',clases,' jornadas con registro) · ',
            COALESCE(CONCAT('promedio reciente ',promedio), 'sin promedio reciente'),
            ' · ',pendientes,' actividades vencidas sin entrega.')
    FROM ay_senales;
    INSERT INTO factor_riesgo (prediccion_id,variable,valor,contribucion,descripcion)
    SELECT id,'promedio',CAST(promedio AS text),0.35,
        CONCAT('Promedio reciente de ',promedio,' sobre 20.')
    FROM ay_senales WHERE nivel<>'BAJO' AND promedio<12;
    INSERT INTO factor_riesgo (prediccion_id,variable,valor,contribucion,descripcion)
    SELECT id,'asistencia',CONCAT(asistencia,' %'),0.30,
        CONCAT(faltas,' faltas sin justificar en ',clases,' jornadas con registro.')
    FROM ay_senales WHERE nivel<>'BAJO' AND asistencia<90;
    INSERT INTO factor_riesgo (prediccion_id,variable,valor,contribucion,descripcion)
    SELECT id,'pendientes',CAST(pendientes AS text),0.20,
        CONCAT(pendientes,' actividades vencidas sin entrega en los últimos 25 días.')
    FROM ay_senales WHERE nivel<>'BAJO' AND pendientes>=3;
    INSERT INTO recomendacion (prediccion_id,descripcion,prioridad)
    SELECT id,CASE nivel WHEN 'ALTO' THEN 'El tutor debe revisar el caso, conversar con el estudiante y acordar un seguimiento.'
        ELSE 'Revisar la ficha académica y comprobar el avance en el próximo corte.' END,
        (CASE WHEN nivel='ALTO' THEN 1 ELSE 2 END)
    FROM ay_senales WHERE nivel<>'BAJO';

    -- Una alerta por estudiante y bimestre. Solo se cierra por recuperación
    -- después de dos cortes BAJO consecutivos posteriores al inicio del seguimiento.
    CREATE TEMPORARY TABLE ay_alertas ON COMMIT DROP AS
    SELECT h.matricula_id,h.subperiodo_id,h.prediccion_id,h.inicio,h.recuperacion,
        a.tutor_docente_id AS tutor,doc.usuario_id AS usuario_tutor,
        COALESCE(h.recuperacion,(CASE WHEN b.estado='CERRADO' THEN b.fecha_cierre_notas ELSE NULL END)) AS cierre,
        (CASE WHEN b.estado='CERRADO' THEN b.fecha_cierre_notas ELSE v_fecha_corte END) AS limite
    FROM (
        SELECT s.matricula_id,s.subperiodo_id,
            MIN(CASE WHEN s.nivel='ALTO' THEN s.id END) AS prediccion_id,
            MIN(s.primer_alto) AS inicio,
            MIN(CASE WHEN s.nivel='BAJO' AND s.previo='BAJO' AND s.fecha_previa>s.ultimo_no_bajo
                AND ((s.fecha)::date - (s.fecha_previa)::date)>=5
                THEN s.fecha END) AS recuperacion
        FROM (
            SELECT ss.*,
                LAG(ss.nivel) OVER (PARTITION BY ss.matricula_id,ss.subperiodo_id ORDER BY ss.fecha) AS previo,
                LAG(ss.fecha) OVER (PARTITION BY ss.matricula_id,ss.subperiodo_id ORDER BY ss.fecha) AS fecha_previa,
                MAX(CASE WHEN ss.nivel<>'BAJO' THEN ss.fecha END) OVER
                    (PARTITION BY ss.matricula_id,ss.subperiodo_id) AS ultimo_no_bajo,
                MIN(CASE WHEN ss.nivel='ALTO' THEN ss.fecha END) OVER
                    (PARTITION BY ss.matricula_id,ss.subperiodo_id) AS primer_alto
            FROM ay_senales ss
        ) AS s
        GROUP BY s.matricula_id,s.subperiodo_id HAVING BOOL_OR(s.nivel='ALTO')
    ) AS h
    JOIN matricula m ON m.id=h.matricula_id JOIN aula a ON a.id=m.aula_id
    JOIN docente doc ON doc.id=a.tutor_docente_id JOIN subperiodo b ON b.id=h.subperiodo_id;

    INSERT INTO alerta_estudiantil
        (id,prediccion_id,matricula_id,subperiodo_id,responsable_docente_id,
         estado,justificacion_cambio,fecha_creacion,fecha_cierre)
    SELECT prediccion_id,prediccion_id,matricula_id,subperiodo_id,tutor,
        CASE WHEN cierre IS NOT NULL THEN 'CERRADA'
            WHEN ((limite)::date - (inicio)::date)>=3 THEN 'EN_SEGUIMIENTO' ELSE 'NUEVA' END,
        CASE WHEN recuperacion IS NOT NULL THEN 'El tutor verificó dos cortes consecutivos con riesgo bajo.'
            WHEN cierre IS NOT NULL THEN 'Cierre bimestral con el riesgo vigente. Revaluar en el siguiente periodo.'
            WHEN ((limite)::date - (inicio)::date)>=3 THEN 'El tutor inició el acompañamiento académico.' END,
        ((inicio)::date + ('20:01')::time),(CASE WHEN cierre IS NULL THEN NULL ELSE ((cierre)::date + ('20:15')::time) END)
    FROM ay_alertas;
    INSERT INTO historial_alerta (alerta_id,accion,detalle,usuario_id,fecha)
    SELECT prediccion_id,'GENERADA','Riesgo académico alto en el corte semanal.',NULL,((inicio)::date + ('20:01')::time)
    FROM ay_alertas;
    INSERT INTO historial_alerta (alerta_id,accion,detalle,usuario_id,fecha)
    SELECT prediccion_id,'ASIGNADA_DOCENTE_AULA','Se asignó al tutor del aula para revisar el caso.',
        NULL,((inicio)::date + ('20:02')::time)
    FROM ay_alertas;
    INSERT INTO historial_alerta (alerta_id,accion,detalle,usuario_id,fecha)
    SELECT prediccion_id,'ESTADO_CAMBIADO','El tutor revisó la alerta e inició el seguimiento.',
        usuario_tutor,((((inicio)::date + (3)::int))::date + ('14:30')::time)
    FROM ay_alertas WHERE ((COALESCE(cierre,limite))::date - (inicio)::date)>=3;
    INSERT INTO intervencion (alerta_id,responsable_id,tipo,descripcion,fecha,resultado,created_at)
    SELECT prediccion_id,usuario_tutor,'Entrevista de tutoría',
        'Se revisaron la asistencia, los cursos con menor promedio y las actividades pendientes.',
        ((inicio)::date + (3)::int),'Se acordó un calendario breve de regularización y revisión.',
        ((((inicio)::date + (3)::int))::date + ('15:00')::time)
    FROM ay_alertas WHERE ((COALESCE(cierre,limite))::date - (inicio)::date)>=3;
    INSERT INTO intervencion (alerta_id,responsable_id,tipo,descripcion,fecha,resultado,created_at)
    SELECT prediccion_id,usuario_tutor,'Seguimiento académico',
        'Se verificaron los compromisos con el estudiante y se revisaron los registros recientes.',
        ((inicio)::date + (10)::int),'Se programó una nueva revisión de asistencia y calificaciones.',
        ((((inicio)::date + (10)::int))::date + ('15:00')::time)
    FROM ay_alertas WHERE ((COALESCE(cierre,limite))::date - (inicio)::date)>=10;
    INSERT INTO intervencion (alerta_id,responsable_id,tipo,descripcion,fecha,resultado,created_at)
    SELECT prediccion_id,usuario_tutor,'Verificación de recuperación',
        'Se cotejaron los dos últimos cortes con los compromisos registrados en la ficha del estudiante.',
        recuperacion,'Mejora sostenida confirmada. Se cierra el acompañamiento intensivo.',
        ((recuperacion)::date + ('20:10')::time)
    FROM ay_alertas WHERE recuperacion IS NOT NULL;
    INSERT INTO historial_alerta (alerta_id,accion,detalle,usuario_id,fecha)
    SELECT i.alerta_id,'INTERVENCION',CONCAT(i.tipo,'. ',i.resultado),i.responsable_id,i.created_at
    FROM intervencion i;
    INSERT INTO historial_alerta (alerta_id,accion,detalle,usuario_id,fecha)
    SELECT prediccion_id,'CERRADA',
        (CASE WHEN recuperacion IS NULL THEN 'Cierre bimestral. El caso requiere revaluación.' ELSE 'El tutor confirmó la mejora en dos cortes consecutivos.' END),
        usuario_tutor,((cierre)::date + ('20:15')::time)
    FROM ay_alertas WHERE cierre IS NOT NULL;
    INSERT INTO notificacion (usuario_id,tipo,titulo,mensaje,enlace,created_at)
    SELECT usuario_tutor,'ALERTA_ESTUDIANTIL','Alerta de riesgo académico',
        CONCAT('Revisa el seguimiento de ',e.codigo,' en tu aula.'),
        '/docente/alertas',((al.inicio)::date + ('20:03')::time)
    FROM ay_alertas al JOIN matricula m ON m.id=al.matricula_id JOIN estudiante e ON e.id=m.estudiante_id
    WHERE al.subperiodo_id=20264 AND al.cierre IS NULL;

    -- Comprobaciones antes de confirmar el lote.
    IF EXISTS (
        SELECT 1 FROM aula a LEFT JOIN matricula m ON m.aula_id=a.id
        GROUP BY a.id HAVING COUNT(m.id) NOT BETWEEN 15 AND 20
    ) OR EXISTS (
        SELECT 1 FROM aula a JOIN grado g ON g.id=a.grado_id
        JOIN curso_aula c ON c.aula_id=a.id
        GROUP BY a.id,g.nivel,a.tutor_docente_id
        HAVING (g.nivel='PRIMARIA' AND
                    (COUNT(DISTINCT c.docente_id)<>1 OR MIN(c.docente_id)<>a.tutor_docente_id))
            OR (g.nivel='SECUNDARIA' AND
                    (COUNT(DISTINCT c.docente_id)<2 OR NOT BOOL_OR(c.docente_id=a.tutor_docente_id)))
    ) OR EXISTS (
        SELECT 1 FROM horario h JOIN curso_aula c ON c.id=h.curso_aula_id JOIN aula a ON a.id=c.aula_id
        GROUP BY a.periodo_id,c.docente_id,h.dia_semana,h.hora_inicio HAVING COUNT(*)>1
    ) THEN
        RAISE EXCEPTION 'Revisa el tamaño de los salones, las asignaciones docentes o los cruces de horario.';
    END IF;

    -- Los identificadores explícitos requieren avanzar las secuencias de identidad.
    FOREACH v_tabla IN ARRAY ARRAY['rol','institucion','grado','seccion','tipo_evaluacion','tipo_incidencia','asignatura','modelo_ml','periodo_academico','persona','usuario','docente','personal_administrativo','subperiodo','aula','curso_aula','estudiante','matricula','evaluacion','prediccion_riesgo','alerta_estudiantil'] LOOP
        v_secuencia := pg_get_serial_sequence(format('%I',v_tabla),'id')::regclass;
        EXECUTE format('SELECT COALESCE(MAX(id),0)+1 FROM %I',v_tabla) INTO v_siguiente;
        EXECUTE format('ALTER SEQUENCE %s RESTART WITH %s',v_secuencia,v_siguiente);
    END LOOP;
END;
$carga$;

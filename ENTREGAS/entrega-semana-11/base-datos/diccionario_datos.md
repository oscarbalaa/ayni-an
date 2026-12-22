# Diccionario de datos de AYNI

Generado desde la base de datos con `php artisan ayni:documentar-bd`. **No editar a mano.**

44 tablas · PostgreSQL 18 · `UTF8` · un esquema por colegio

## Seguridad

### `rol`

Roles de acceso. El coordinador es un docente con ámbito de coordinación.

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('rol_id_seq'::regclass)` |  |
| `codigo` | character varying(20) | No | Única |  | ADMIN, DOCENTE o ESTUDIANTE |
| `nombre` | character varying(60) | No |  |  |  |

**Restricciones:**

- `ck_rol_codigo`: `codigo IN ('ADMIN', 'DOCENTE', 'ESTUDIANTE')`

### `usuario`

Cuentas de acceso al sistema

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('usuario_id_seq'::regclass)` |  |
| `rol_id` | bigint | No | FK → rol |  |  |
| `username` | character varying(60) | No | Única |  | Admin: nombre de usuario; docente: DNI; estudiante: código |
| `email` | character varying(120) | Sí | Única |  | Correo para recuperar la contraseña |
| `password_hash` | character varying(255) | No |  |  | Contraseña cifrada con bcrypt |
| `estado` | character varying(15) | No |  | `'ACTIVO'::character varying` | ACTIVO, INACTIVO o BLOQUEADO |
| `intentos_fallidos` | smallint | No |  | `'0'::smallint` | Intentos de ingreso fallidos seguidos |
| `bloqueado_hasta` | timestamp(0) without time zone | Sí |  |  | Fin del bloqueo temporal; NULL con estado BLOQUEADO = hasta que el admin desbloquee |
| `debe_cambiar_password` | boolean | No |  | `false` | Contraseña temporal: debe cambiarla al ingresar |
| `ultimo_acceso` | timestamp(0) without time zone | Sí |  |  |  |
| `creado_por` | bigint | Sí | FK → usuario |  |  |
| `actualizado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_usuario_estado`: `estado IN ('ACTIVO', 'INACTIVO', 'BLOQUEADO')`

### `auditoria`

Registro de quién cambió qué y cuándo

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('auditoria_id_seq'::regclass)` |  |
| `usuario_id` | bigint | Sí | FK → usuario |  |  |
| `accion` | character varying(40) | No |  |  | CREAR, ACTUALIZAR, ELIMINAR, DESBLOQUEAR, CERRAR_BIMESTRE… |
| `entidad` | character varying(60) | No |  |  | Tabla afectada |
| `entidad_id` | bigint | Sí |  |  |  |
| `detalle` | json | Sí |  |  | Valores antes/después |
| `ip` | character varying(45) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

### `recuperacion_password`

Enlaces de recuperación de contraseña (un solo uso, 30 minutos)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('recuperacion_password_id_seq'::regclass)` |  |
| `usuario_id` | bigint | No | FK → usuario |  |  |
| `token_hash` | character(64) | No | Única |  | SHA-256 del token enviado por correo |
| `expira_en` | timestamp(0) without time zone | No |  |  |  |
| `usado_en` | timestamp(0) without time zone | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

### `captcha_desafio`

Captchas propios del login (un solo uso, 5 minutos)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | uuid | No | PK |  |  |
| `respuesta_hash` | character varying(255) | No |  |  | Respuesta cifrada; nunca se guarda en claro |
| `expira_en` | timestamp(0) without time zone | No |  |  |  |
| `usado_en` | timestamp(0) without time zone | Sí |  |  |  |
| `ip` | character varying(45) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

### `uso_prediccion`

Una fila por estudiante y corte semanal evaluado con la IA: es lo que descuenta del plan

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `matricula_id` | bigint | No | PK FK → matricula |  |  |
| `corte` | date | No | PK |  | Lunes de la semana evaluada |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

## Personas

### `persona`

Datos personales comunes de administrativos, docentes y estudiantes

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('persona_id_seq'::regclass)` |  |
| `tipo_documento` | character varying(15) | No |  | `'DNI'::character varying` | DNI, CE o PASAPORTE |
| `numero_documento` | character varying(20) | No |  |  |  |
| `nombres` | character varying(100) | No |  |  |  |
| `apellidos` | character varying(100) | No |  |  |  |
| `fecha_nacimiento` | date | Sí |  |  |  |
| `sexo` | character(1) | Sí |  |  | M o F |
| `celular` | character varying(20) | Sí |  |  |  |
| `correo` | character varying(120) | Sí |  |  |  |
| `direccion` | character varying(200) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_persona_sexo`: `sexo IS NULL OR (sexo IN ('M', 'F'))`
- `ck_persona_tipo_documento`: `tipo_documento IN ('DNI', 'CE', 'PASAPORTE')`

### `personal_administrativo`

Personal administrativo (rol ADMIN)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('personal_administrativo_id_seq'::regclass)` |  |
| `persona_id` | bigint | No | Única FK → persona |  |  |
| `usuario_id` | bigint | No | Única FK → usuario |  |  |
| `cargo` | character varying(80) | Sí |  |  |  |
| `estado` | character varying(10) | No |  | `'ACTIVO'::character varying` |  |

**Restricciones:**

- `ck_administrativo_estado`: `estado IN ('ACTIVO', 'INACTIVO')`

### `docente`

Docentes (rol DOCENTE; algunos también coordinan)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('docente_id_seq'::regclass)` |  |
| `persona_id` | bigint | No | Única FK → persona |  |  |
| `usuario_id` | bigint | No | Única FK → usuario |  |  |
| `titulo` | character varying(120) | Sí |  |  |  |
| `especialidad` | character varying(100) | Sí |  |  |  |
| `fecha_inicio_contrato` | date | Sí |  |  |  |
| `fecha_fin_contrato` | date | Sí |  |  |  |
| `estado` | character varying(10) | No |  | `'ACTIVO'::character varying` | ACTIVO, INACTIVO o LICENCIA |

**Restricciones:**

- `ck_docente_contrato`: `fecha_fin_contrato IS NULL OR fecha_fin_contrato >= fecha_inicio_contrato`
- `ck_docente_estado`: `estado IN ('ACTIVO', 'INACTIVO', 'LICENCIA')`

### `estudiante`

Estudiantes (rol ESTUDIANTE)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('estudiante_id_seq'::regclass)` |  |
| `persona_id` | bigint | No | Única FK → persona |  |  |
| `usuario_id` | bigint | No | Única FK → usuario |  |  |
| `codigo` | character varying(30) | No | Única |  | E-AAAA-NNN; también es su usuario |
| `fecha_ingreso` | date | Sí |  |  |  |
| `estado` | character varying(15) | No |  | `'ACTIVO'::character varying` | ACTIVO, RETIRADO, TRASLADADO o EGRESADO |
| `origen` | character varying(10) | No |  | `'MANUAL'::character varying` | MANUAL o EXCEL |

**Restricciones:**

- `ck_estudiante_estado`: `estado IN ('ACTIVO', 'RETIRADO', 'TRASLADADO', 'EGRESADO')`
- `ck_estudiante_origen`: `origen IN ('MANUAL', 'EXCEL')`

### `apoderado`

Apoderados del estudiante (sin acceso al sistema en la Unidad 1)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('apoderado_id_seq'::regclass)` |  |
| `estudiante_id` | bigint | No | Única FK → estudiante |  |  |
| `nombres` | character varying(150) | No |  |  | Nombre completo |
| `celular` | character varying(20) | Sí |  |  |  |
| `correo` | character varying(120) | Sí |  |  |  |
| `parentesco` | character varying(40) | Sí |  |  | Padre, Madre, Tutor legal, Abuelo(a), Tío(a), Hermano(a), Otro |
| `es_principal` | boolean | No |  | `false` |  |

## Configuración

### `institucion`

Datos y parámetros del colegio (una sola fila)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('institucion_id_seq'::regclass)` |  |
| `nombre` | character varying(150) | No |  |  |  |
| `codigo_modular` | character varying(20) | Sí |  |  |  |
| `ugel` | character varying(80) | Sí |  |  |  |
| `direccion` | character varying(200) | Sí |  |  |  |
| `telefono` | character varying(20) | Sí |  |  |  |
| `correo` | character varying(120) | Sí |  |  |  |
| `nota_aprobatoria` | numeric(4,2) | No |  | `'11'::numeric` | Promedio mínimo para aprobar |
| `umbral_asistencia_alto` | smallint | No |  | `'85'::smallint` | % de asistencia por debajo del cual el riesgo es ALTO |
| `umbral_asistencia_medio` | smallint | No |  | `'90'::smallint` | % de asistencia por debajo del cual el riesgo es MEDIO |
| `umbral_promedio_alto` | numeric(4,2) | No |  | `'11'::numeric` | Promedio por debajo del cual (con pendientes) el riesgo es ALTO |
| `umbral_promedio_medio` | numeric(4,2) | No |  | `'12'::numeric` | Promedio por debajo del cual el riesgo es MEDIO |
| `umbral_pendientes_alto` | smallint | No |  | `'3'::smallint` | Entregas pendientes que, con promedio bajo, dan riesgo ALTO |
| `dias_cierre_bimestre` | smallint | No |  | `'7'::smallint` | Días después del fin del bimestre para la fecha de cierre por defecto |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |
| `logo_id` | bigint | Sí | FK → archivo |  |  |
| `mision` | character varying(600) | Sí |  |  |  |
| `idioma` | character varying(2) | No |  | `'es'::character varying` | es, en o qu |

**Restricciones:**

- `ck_institucion_asistencia`: `umbral_asistencia_alto < umbral_asistencia_medio AND umbral_asistencia_medio <= 100`
- `ck_institucion_idioma`: `idioma IN ('es', 'en', 'qu')`
- `ck_institucion_nota`: `nota_aprobatoria >= 0 AND nota_aprobatoria <= 20`
- `ck_institucion_promedio`: `umbral_promedio_alto <= umbral_promedio_medio AND umbral_promedio_medio <= 20`

### `escala_literal`

Equivalencia de la nota vigesimal a AD/A/B/C (solo para mostrar)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('escala_literal_id_seq'::regclass)` |  |
| `codigo` | character varying(3) | No | Única |  | AD, A, B o C |
| `descripcion` | character varying(80) | No |  |  |  |
| `nota_minima` | numeric(4,2) | No |  |  |  |
| `nota_maxima` | numeric(4,2) | No |  |  |  |
| `orden` | smallint | No |  |  |  |

**Restricciones:**

- `ck_escala_rango`: `nota_minima >= 0 AND nota_maxima <= 20 AND nota_minima <= nota_maxima`

## Estructura académica

### `periodo_academico`

Año escolar

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('periodo_academico_id_seq'::regclass)` |  |
| `nombre` | character varying(60) | No | Única |  | Ej. 2026 |
| `fecha_inicio` | date | No |  |  |  |
| `fecha_fin` | date | No |  |  |  |
| `estado` | character varying(15) | No |  | `'PLANIFICADO'::character varying` | PLANIFICADO, EN_CURSO o CERRADO |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_periodo_estado`: `estado IN ('PLANIFICADO', 'EN_CURSO', 'CERRADO')`
- `ck_periodo_fechas`: `fecha_fin > fecha_inicio`

### `subperiodo`

Bimestres del periodo

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('subperiodo_id_seq'::regclass)` |  |
| `periodo_id` | bigint | No | FK → periodo_academico |  |  |
| `numero` | smallint | No |  |  | 1 a 4 |
| `nombre` | character varying(40) | No |  |  | Ej. III Bimestre |
| `fecha_inicio` | date | No |  |  |  |
| `fecha_fin` | date | No |  |  |  |
| `fecha_cierre_notas` | date | No |  |  | Al llegar esta fecha el bimestre se cierra solo |
| `estado` | character varying(10) | No |  | `'ABIERTO'::character varying` | ABIERTO o CERRADO |
| `cerrado_en` | timestamp(0) without time zone | Sí |  |  |  |
| `cerrado_por` | bigint | Sí | FK → usuario |  |  |

**Restricciones:**

- `ck_subperiodo_estado`: `estado IN ('ABIERTO', 'CERRADO')`
- `ck_subperiodo_fechas`: `fecha_fin > fecha_inicio AND fecha_cierre_notas >= fecha_inicio`
- `ck_subperiodo_numero`: `numero >= 1 AND numero <= 4`

### `grado`

Grados de primaria (1.º-6.º) y secundaria (1.º-5.º)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('grado_id_seq'::regclass)` |  |
| `nivel` | character varying(15) | No |  |  | PRIMARIA o SECUNDARIA |
| `numero` | smallint | No |  |  |  |
| `nombre` | character varying(40) | No |  |  | Ej. Tercero |
| `orden` | smallint | No |  |  |  |

**Restricciones:**

- `ck_grado_nivel`: `nivel IN ('PRIMARIA', 'SECUNDARIA')`
- `ck_grado_numero`: `numero >= 1 AND (nivel = 'PRIMARIA' AND numero <= 6 OR nivel = 'SECUNDARIA' AND numero <= 5)`

### `seccion`

Secciones: "Única" o letras A, B, C…

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('seccion_id_seq'::regclass)` |  |
| `nombre` | character varying(10) | No | Única |  |  |

### `aula`

Grado + sección en un periodo

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('aula_id_seq'::regclass)` |  |
| `periodo_id` | bigint | No | FK → periodo_academico |  |  |
| `grado_id` | bigint | No | FK → grado |  |  |
| `seccion_id` | bigint | No | FK → seccion |  |  |
| `tutor_docente_id` | bigint | Sí | FK → docente |  |  |
| `capacidad` | smallint | No |  | `'30'::smallint` |  |
| `ambiente` | character varying(40) | Sí |  |  | Ej. Aula 12 |

**Restricciones:**

- `ck_aula_capacidad`: `capacidad >= 1 AND capacidad <= 60`

### `coordinacion`

Docentes que coordinan un aula, un grado, un nivel o todo el colegio

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('coordinacion_id_seq'::regclass)` |  |
| `docente_id` | bigint | No | FK → docente |  |  |
| `periodo_id` | bigint | No | FK → periodo_academico |  |  |
| `ambito` | character varying(15) | No |  |  | AULA, GRADO, NIVEL o INSTITUCION |
| `aula_id` | bigint | Sí | FK → aula |  |  |
| `grado_id` | bigint | Sí | FK → grado |  |  |
| `nivel` | character varying(15) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_coordinacion_ambito`: `ambito = 'AULA' AND aula_id IS NOT NULL AND grado_id IS NULL AND nivel IS NULL OR ambito = 'GRADO' AND grado_id IS NOT NULL AND aula_id IS NULL AND nivel IS NULL OR ambito = 'NIVEL' AND (nivel IN ('PRIMARIA', 'SECUNDARIA')) AND aula_id IS NULL AND grado_id IS NULL OR ambito = 'INSTITUCION' AND aula_id IS NULL AND grado_id IS NULL AND nivel IS NULL`

### `matricula`

Matrícula del estudiante en un aula del periodo (una por año)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('matricula_id_seq'::regclass)` |  |
| `estudiante_id` | bigint | No | FK → estudiante |  |  |
| `aula_id` | bigint | No | FK → aula |  |  |
| `periodo_id` | bigint | No | FK → periodo_academico |  |  |
| `fecha` | date | No |  |  |  |
| `estado` | character varying(10) | No |  | `'ACTIVA'::character varying` | ACTIVA, RETIRADA o ANULADA |
| `motivo` | character varying(300) | Sí |  |  | Motivo del retiro o la anulación |
| `registrado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_matricula_estado`: `estado IN ('ACTIVA', 'RETIRADA', 'ANULADA')`

### `asignatura`

Asignaturas o cursos

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('asignatura_id_seq'::regclass)` |  |
| `codigo` | character varying(20) | Sí | Única |  |  |
| `nombre` | character varying(100) | No |  |  |  |
| `horas_semanales` | smallint | Sí |  |  |  |
| `estado` | character varying(10) | No |  | `'ACTIVO'::character varying` |  |

**Restricciones:**

- `ck_asignatura_estado`: `estado IN ('ACTIVO', 'INACTIVO')`
- `ck_asignatura_horas`: `horas_semanales IS NULL OR horas_semanales >= 1 AND horas_semanales <= 20`

### `curso_aula`

Carga académica: asignatura dictada en un aula por un docente

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('curso_aula_id_seq'::regclass)` |  |
| `aula_id` | bigint | No | FK → aula |  |  |
| `asignatura_id` | bigint | No | FK → asignatura |  |  |
| `docente_id` | bigint | No | FK → docente |  |  |

### `horario`

Bloques semanales de cada curso

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('horario_id_seq'::regclass)` |  |
| `curso_aula_id` | bigint | No | FK → curso_aula |  |  |
| `dia_semana` | smallint | No |  |  | 1 = lunes … 7 = domingo |
| `hora_inicio` | time(0) without time zone | No |  |  |  |
| `hora_fin` | time(0) without time zone | No |  |  |  |
| `ambiente` | character varying(40) | Sí |  |  |  |

**Restricciones:**

- `ck_horario_dia`: `dia_semana >= 1 AND dia_semana <= 7`
- `ck_horario_horas`: `hora_fin > hora_inicio`

## Seguimiento académico

### `tipo_evaluacion`

Tipos de evaluación configurables

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('tipo_evaluacion_id_seq'::regclass)` |  |
| `nombre` | character varying(40) | No | Única |  | Práctica, Proyecto, Examen, Semanal, Parcial… |
| `estado` | character varying(10) | No |  | `'ACTIVO'::character varying` |  |

**Restricciones:**

- `ck_tipo_evaluacion_estado`: `estado IN ('ACTIVO', 'INACTIVO')`

### `archivo`

Archivos subidos (entregas y material de apoyo); se guardan fuera de la carpeta pública

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('archivo_id_seq'::regclass)` |  |
| `disco` | character varying(20) | No |  | `'local'::character varying` |  |
| `ruta` | character varying(255) | No |  |  |  |
| `nombre_original` | character varying(255) | No |  |  |  |
| `tipo_mime` | character varying(100) | No |  |  |  |
| `tamano_bytes` | integer | No |  |  |  |
| `hash_sha256` | character(64) | No |  |  |  |
| `subido_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

### `evaluacion`

Evaluaciones o actividades de un curso en un bimestre

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('evaluacion_id_seq'::regclass)` |  |
| `curso_aula_id` | bigint | No | FK → curso_aula |  |  |
| `subperiodo_id` | bigint | No | FK → subperiodo |  |  |
| `tipo_evaluacion_id` | bigint | No | FK → tipo_evaluacion |  |  |
| `titulo` | character varying(150) | No |  |  |  |
| `indicaciones` | text | Sí |  |  |  |
| `fecha_asignacion` | date | No |  |  |  |
| `fecha_limite` | date | No |  |  | Se puede entregar hasta las 11:59 p. m. de este día |
| `peso` | smallint | No |  | `'1'::smallint` | Peso relativo (1 a 10) en el promedio |
| `creado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |
| `requiere_entrega` | boolean | No |  | `true` | El estudiante sube un archivo |
| `estado` | character varying(10) | No |  | `'PUBLICADA'::character varying` | BORRADOR (solo la ve el docente) o PUBLICADA |
| `puntaje_maximo` | numeric(5,2) | No |  | `'20'::numeric` | La nota se pone de 0 a este puntaje |

**Restricciones:**

- `ck_evaluacion_estado`: `estado IN ('BORRADOR', 'PUBLICADA')`
- `ck_evaluacion_fechas`: `fecha_limite >= fecha_asignacion`
- `ck_evaluacion_peso`: `peso >= 1 AND peso <= 10`
- `ck_evaluacion_puntaje`: `puntaje_maximo >= 1 AND puntaje_maximo <= 100`

### `evaluacion_material`

Material de apoyo de una evaluación

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `evaluacion_id` | bigint | No | PK FK → evaluacion |  |  |
| `archivo_id` | bigint | No | PK FK → archivo |  |  |

### `entrega`

Entrega de un estudiante para una evaluación

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('entrega_id_seq'::regclass)` |  |
| `evaluacion_id` | bigint | No | FK → evaluacion |  |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `archivo_id` | bigint | Sí | FK → archivo |  |  |
| `estado` | character varying(10) | No |  | `'BORRADOR'::character varying` | BORRADOR o ENTREGADA |
| `entregada_en` | timestamp(0) without time zone | Sí |  |  |  |
| `es_tardia` | boolean | No |  | `false` |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_entrega_estado`: `(estado IN ('BORRADOR', 'ENTREGADA')) AND (estado = 'BORRADOR' OR entregada_en IS NOT NULL)`

### `nota_evaluacion`

Nota de cada estudiante en cada evaluación

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('nota_evaluacion_id_seq'::regclass)` |  |
| `evaluacion_id` | bigint | No | FK → evaluacion |  |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `nota` | numeric(5,2) | Sí |  |  | De 0 al puntaje máximo de la evaluación; NULL = aún sin calificar |
| `estado_entrega` | character varying(15) | No |  | `'PENDIENTE'::character varying` | PENDIENTE, ENTREGADO, TARDIO o NO_ENTREGADO |
| `observacion` | character varying(300) | Sí |  |  |  |
| `registrado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_nota_estado_entrega`: `estado_entrega IN ('PENDIENTE', 'ENTREGADO', 'TARDIO', 'NO_ENTREGADO')`
- `ck_nota_rango`: `nota IS NULL OR nota >= 0 AND nota <= 100`

### `calificacion_periodo`

Promedio del estudiante por curso y bimestre

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('calificacion_periodo_id_seq'::regclass)` |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `curso_aula_id` | bigint | No | FK → curso_aula |  |  |
| `subperiodo_id` | bigint | No | FK → subperiodo |  |  |
| `promedio` | numeric(4,2) | Sí |  |  |  |
| `estado` | character varying(15) | No |  | `'BORRADOR'::character varying` | BORRADOR, PUBLICADA o CERRADA |
| `publicado_en` | timestamp(0) without time zone | Sí |  |  |  |
| `publicado_por` | bigint | Sí | FK → usuario |  |  |
| `cerrado_en` | timestamp(0) without time zone | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_calificacion_estado`: `estado IN ('BORRADOR', 'PUBLICADA', 'CERRADA')`
- `ck_calificacion_promedio`: `promedio IS NULL OR promedio >= 0 AND promedio <= 20`

### `sesion_clase`

Clase dictada en una fecha (una por curso y día)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('sesion_clase_id_seq'::regclass)` |  |
| `curso_aula_id` | bigint | No | FK → curso_aula |  |  |
| `subperiodo_id` | bigint | No | FK → subperiodo |  |  |
| `fecha` | date | No |  |  |  |
| `tema` | character varying(200) | Sí |  |  |  |
| `estado` | character varying(10) | No |  | `'BORRADOR'::character varying` | BORRADOR o DEFINITIVO |
| `registrado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_sesion_estado`: `estado IN ('BORRADOR', 'DEFINITIVO')`

### `asistencia`

Asistencia de cada estudiante en cada clase

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('asistencia_id_seq'::regclass)` |  |
| `sesion_clase_id` | bigint | No | FK → sesion_clase |  |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `estado` | character(1) | No |  |  | P presente, F falta, T tardanza, J justificada |
| `observacion` | character varying(300) | Sí |  |  |  |
| `registrado_por` | bigint | Sí | FK → usuario |  |  |
| `modificado_por` | bigint | Sí | FK → usuario |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_asistencia_estado`: `estado IN ('P', 'F', 'T', 'J')`

### `tipo_incidencia`

Tipos de incidencia

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('tipo_incidencia_id_seq'::regclass)` |  |
| `nombre` | character varying(60) | No | Única |  |  |
| `descripcion` | character varying(250) | Sí |  |  |  |

### `incidencia`

Incidencias registradas a un estudiante

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('incidencia_id_seq'::regclass)` |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `tipo_incidencia_id` | bigint | No | FK → tipo_incidencia |  |  |
| `registrado_por` | bigint | No | FK → usuario |  |  |
| `fecha` | date | No |  |  |  |
| `gravedad` | character varying(10) | No |  |  | LEVE, MODERADA o GRAVE |
| `descripcion` | character varying(500) | No |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_incidencia_gravedad`: `gravedad IN ('LEVE', 'MODERADA', 'GRAVE')`

### `llamada_direccion`

Veces que un estudiante fue llamado a Dirección

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('llamada_direccion_id_seq'::regclass)` |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `incidencia_id` | bigint | Sí | FK → incidencia |  |  |
| `registrado_por` | bigint | No | FK → usuario |  |  |
| `fecha` | date | No |  |  |  |
| `motivo` | character varying(300) | No |  |  |  |
| `cita_apoderado` | boolean | No |  | `false` | Se citó al apoderado |
| `acuerdo` | character varying(400) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

## Riesgo, alertas y notificaciones

### `modelo_ml`

Modelo que calcula el riesgo: reglas-v0 (Unidad 1) o ML (Unidad 2)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('modelo_ml_id_seq'::regclass)` |  |
| `nombre` | character varying(80) | No |  |  |  |
| `version` | character varying(30) | No |  |  |  |
| `algoritmo` | character varying(60) | Sí |  |  |  |
| `metricas` | json | Sí |  |  |  |
| `fecha_entrenamiento` | timestamp(0) without time zone | Sí |  |  |  |
| `activo` | boolean | No |  | `false` |  |

### `prediccion_riesgo`

Nivel de riesgo calculado para un estudiante en un bimestre

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('prediccion_riesgo_id_seq'::regclass)` |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `subperiodo_id` | bigint | No | FK → subperiodo |  |  |
| `modelo_id` | bigint | No | FK → modelo_ml |  |  |
| `fecha` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |
| `probabilidad` | numeric(5,4) | No |  |  | 0 a 1 |
| `nivel_riesgo` | character varying(10) | No |  |  | BAJO, MEDIO o ALTO |
| `features` | json | No |  |  | Valores que vio el modelo |
| `resumen_texto` | text | Sí |  |  |  |

**Restricciones:**

- `ck_prediccion_nivel`: `nivel_riesgo IN ('BAJO', 'MEDIO', 'ALTO')`
- `ck_prediccion_probabilidad`: `probabilidad >= 0 AND probabilidad <= 1`

### `factor_riesgo`

Factores que explican la predicción (reglas activadas o valores SHAP)

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('factor_riesgo_id_seq'::regclass)` |  |
| `prediccion_id` | bigint | No | FK → prediccion_riesgo |  |  |
| `variable` | character varying(80) | No |  |  |  |
| `valor` | character varying(80) | Sí |  |  |  |
| `contribucion` | numeric(8,4) | No |  |  | Positiva sube el riesgo; negativa lo baja |
| `descripcion` | character varying(300) | Sí |  |  |  |

### `recomendacion`

Recomendaciones de intervención de una predicción

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('recomendacion_id_seq'::regclass)` |  |
| `prediccion_id` | bigint | No | FK → prediccion_riesgo |  |  |
| `descripcion` | character varying(400) | No |  |  |  |
| `prioridad` | smallint | No |  | `'2'::smallint` | 1 alta, 2 media, 3 baja |

**Restricciones:**

- `ck_recomendacion_prioridad`: `prioridad >= 1 AND prioridad <= 3`

### `alerta_estudiantil`

Alerta de riesgo académico con seguimiento

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('alerta_estudiantil_id_seq'::regclass)` |  |
| `prediccion_id` | bigint | No | Única FK → prediccion_riesgo |  |  |
| `matricula_id` | bigint | No | FK → matricula |  |  |
| `subperiodo_id` | bigint | No | FK → subperiodo |  |  |
| `responsable_docente_id` | bigint | No | FK → docente |  |  |
| `estado` | character varying(15) | No |  | `'NUEVA'::character varying` | NUEVA, EN_SEGUIMIENTO, CERRADA o DESCARTADA |
| `justificacion_cambio` | character varying(400) | Sí |  |  |  |
| `fecha_creacion` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |
| `fecha_cierre` | timestamp(0) without time zone | Sí |  |  |  |

**Restricciones:**

- `ck_alerta_cierre`: `fecha_cierre IS NULL OR fecha_cierre >= fecha_creacion`
- `ck_alerta_estado`: `estado IN ('NUEVA', 'EN_SEGUIMIENTO', 'CERRADA', 'DESCARTADA')`

### `intervencion`

Acciones realizadas para atender una alerta

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('intervencion_id_seq'::regclass)` |  |
| `alerta_id` | bigint | No | FK → alerta_estudiantil |  |  |
| `responsable_id` | bigint | No | FK → usuario |  |  |
| `tipo` | character varying(60) | No |  |  |  |
| `descripcion` | character varying(500) | Sí |  |  |  |
| `fecha` | date | No |  |  |  |
| `resultado` | character varying(300) | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

### `historial_alerta`

Historial de cambios de una alerta

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('historial_alerta_id_seq'::regclass)` |  |
| `alerta_id` | bigint | No | FK → alerta_estudiantil |  |  |
| `accion` | character varying(30) | No |  |  |  |
| `detalle` | character varying(400) | Sí |  |  |  |
| `usuario_id` | bigint | Sí | FK → usuario |  |  |
| `fecha` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |

**Restricciones:**

- `ck_historial_accion`: `accion IN ('GENERADA', 'ASIGNADA_DOCENTE_AULA', 'REASIGNADA', 'NIVEL_ACTUALIZADO', 'INTERVENCION', 'ESTADO_CAMBIADO', 'CERRADA')`

### `alerta_administrativa`

Avisos operativos para el administrador

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('alerta_administrativa_id_seq'::regclass)` |  |
| `tipo` | character varying(40) | No |  |  | USUARIO_BLOQUEADO, ESTUDIANTE_SIN_MATRICULA, DOCENTE_SIN_ASISTENCIA, CURSO_SIN_DOCENTE, AULA_SIN_TUTOR, NOTAS_PENDIENTES_CIERRE |
| `severidad` | character varying(10) | No |  |  | CRITICO, ATENCION o PENDIENTE |
| `titulo` | character varying(150) | No |  |  |  |
| `detalle` | character varying(300) | Sí |  |  |  |
| `entidad` | character varying(60) | Sí |  |  |  |
| `entidad_id` | bigint | Sí |  |  |  |
| `clave` | character varying(120) | No | Única |  | Evita duplicar la misma alerta abierta |
| `estado` | character varying(10) | No |  | `'ABIERTA'::character varying` | ABIERTA o RESUELTA |
| `resuelta_en` | timestamp(0) without time zone | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Fecha de registro |
| `updated_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` | Última modificación |

**Restricciones:**

- `ck_alerta_admin_estado`: `estado IN ('ABIERTA', 'RESUELTA')`
- `ck_alerta_admin_severidad`: `severidad IN ('CRITICO', 'ATENCION', 'PENDIENTE')`
- `ck_alerta_admin_tipo`: `tipo IN ('USUARIO_BLOQUEADO', 'ESTUDIANTE_SIN_MATRICULA', 'DOCENTE_SIN_ASISTENCIA', 'CURSO_SIN_DOCENTE', 'AULA_SIN_TUTOR', 'NOTAS_PENDIENTES_CIERRE')`

### `notificacion`

Notificaciones de la campana

| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id` | bigint | No | PK | `nextval('notificacion_id_seq'::regclass)` |  |
| `usuario_id` | bigint | No | FK → usuario |  |  |
| `tipo` | character varying(40) | No |  |  | NOTA_PUBLICADA, FALTA_REGISTRADA, ACTIVIDAD_POR_VENCER, ALERTA_ASIGNADA, CIERRE_PROXIMO… |
| `titulo` | character varying(150) | No |  |  |  |
| `mensaje` | character varying(400) | No |  |  |  |
| `enlace` | character varying(255) | Sí |  |  | Pantalla a la que lleva |
| `leida_en` | timestamp(0) without time zone | Sí |  |  |  |
| `created_at` | timestamp(0) without time zone | No |  | `CURRENT_TIMESTAMP` |  |


# Diagrama entidad-relación de AYNI

Generado desde la base de datos con `php artisan ayni:documentar-bd`. GitHub y VS Code muestran el diagrama directamente.

## Seguridad

```mermaid
erDiagram
    rol ||--o{ usuario : "rol_id"
    usuario ||--o{ usuario : "creado_por"
    usuario ||--o{ usuario : "actualizado_por"
    usuario ||--o{ auditoria : "usuario_id"
    usuario ||--o{ recuperacion_password : "usuario_id"
    matricula ||--o{ uso_prediccion : "matricula_id"
    rol {
        bigint id PK
        character codigo UK
        character nombre
    }
    usuario {
        bigint id PK
        bigint rol_id FK
        character username UK
        character email UK
        character password_hash
        character estado
        smallint intentos_fallidos
        timestamp bloqueado_hasta
        boolean debe_cambiar_password
        timestamp ultimo_acceso
        bigint creado_por FK
        bigint actualizado_por FK
        timestamp created_at
        timestamp updated_at
    }
    auditoria {
        bigint id PK
        bigint usuario_id FK
        character accion
        character entidad
        bigint entidad_id
        json detalle
        character ip
        timestamp created_at
    }
    recuperacion_password {
        bigint id PK
        bigint usuario_id FK
        character token_hash UK
        timestamp expira_en
        timestamp usado_en
        timestamp created_at
    }
    captcha_desafio {
        uuid id PK
        character respuesta_hash
        timestamp expira_en
        timestamp usado_en
        character ip
        timestamp created_at
    }
    uso_prediccion {
        bigint matricula_id PK
        date corte PK
        timestamp created_at
    }
    matricula {
        bigint id PK
    }
```

## Personas

```mermaid
erDiagram
    persona ||--o{ personal_administrativo : "persona_id"
    usuario ||--o{ personal_administrativo : "usuario_id"
    persona ||--o{ docente : "persona_id"
    usuario ||--o{ docente : "usuario_id"
    persona ||--o{ estudiante : "persona_id"
    usuario ||--o{ estudiante : "usuario_id"
    estudiante ||--o{ apoderado : "estudiante_id"
    persona {
        bigint id PK
        character tipo_documento
        character numero_documento
        character nombres
        character apellidos
        date fecha_nacimiento
        character sexo
        character celular
        character correo
        character direccion
        timestamp created_at
        timestamp updated_at
    }
    personal_administrativo {
        bigint id PK
        bigint persona_id FK
        bigint usuario_id FK
        character cargo
        character estado
    }
    docente {
        bigint id PK
        bigint persona_id FK
        bigint usuario_id FK
        character titulo
        character especialidad
        date fecha_inicio_contrato
        date fecha_fin_contrato
        character estado
    }
    estudiante {
        bigint id PK
        bigint persona_id FK
        bigint usuario_id FK
        character codigo UK
        date fecha_ingreso
        character estado
        character origen
    }
    apoderado {
        bigint id PK
        bigint estudiante_id FK
        character nombres
        character celular
        character correo
        character parentesco
        boolean es_principal
    }
    usuario {
        bigint id PK
    }
```

## Configuración

```mermaid
erDiagram
    archivo ||--o{ institucion : "logo_id"
    institucion {
        bigint id PK
        character nombre
        character codigo_modular
        character ugel
        character direccion
        character telefono
        character correo
        numeric nota_aprobatoria
        smallint umbral_asistencia_alto
        smallint umbral_asistencia_medio
        numeric umbral_promedio_alto
        numeric umbral_promedio_medio
        smallint umbral_pendientes_alto
        smallint dias_cierre_bimestre
        timestamp created_at
        timestamp updated_at
        bigint logo_id FK
        character mision
        character idioma
    }
    escala_literal {
        bigint id PK
        character codigo UK
        character descripcion
        numeric nota_minima
        numeric nota_maxima
        smallint orden
    }
    archivo {
        bigint id PK
    }
```

## Estructura académica

```mermaid
erDiagram
    periodo_academico ||--o{ subperiodo : "periodo_id"
    usuario ||--o{ subperiodo : "cerrado_por"
    periodo_academico ||--o{ aula : "periodo_id"
    grado ||--o{ aula : "grado_id"
    seccion ||--o{ aula : "seccion_id"
    docente ||--o{ aula : "tutor_docente_id"
    docente ||--o{ coordinacion : "docente_id"
    periodo_academico ||--o{ coordinacion : "periodo_id"
    aula ||--o{ coordinacion : "aula_id"
    grado ||--o{ coordinacion : "grado_id"
    estudiante ||--o{ matricula : "estudiante_id"
    usuario ||--o{ matricula : "registrado_por"
    aula ||--o{ matricula : "aula_id"
    periodo_academico ||--o{ matricula : "periodo_id"
    aula ||--o{ curso_aula : "aula_id"
    asignatura ||--o{ curso_aula : "asignatura_id"
    docente ||--o{ curso_aula : "docente_id"
    curso_aula ||--o{ horario : "curso_aula_id"
    periodo_academico {
        bigint id PK
        character nombre UK
        date fecha_inicio
        date fecha_fin
        character estado
        timestamp created_at
        timestamp updated_at
    }
    subperiodo {
        bigint id PK
        bigint periodo_id FK
        smallint numero
        character nombre
        date fecha_inicio
        date fecha_fin
        date fecha_cierre_notas
        character estado
        timestamp cerrado_en
        bigint cerrado_por FK
    }
    grado {
        bigint id PK
        character nivel
        smallint numero
        character nombre
        smallint orden
    }
    seccion {
        bigint id PK
        character nombre UK
    }
    aula {
        bigint id PK
        bigint periodo_id FK
        bigint grado_id FK
        bigint seccion_id FK
        bigint tutor_docente_id FK
        smallint capacidad
        character ambiente
    }
    coordinacion {
        bigint id PK
        bigint docente_id FK
        bigint periodo_id FK
        character ambito
        bigint aula_id FK
        bigint grado_id FK
        character nivel
        timestamp created_at
        timestamp updated_at
    }
    matricula {
        bigint id PK
        bigint estudiante_id FK
        bigint aula_id FK
        bigint periodo_id FK
        date fecha
        character estado
        character motivo
        bigint registrado_por FK
        timestamp created_at
        timestamp updated_at
    }
    asignatura {
        bigint id PK
        character codigo UK
        character nombre
        smallint horas_semanales
        character estado
    }
    curso_aula {
        bigint id PK
        bigint aula_id FK
        bigint asignatura_id FK
        bigint docente_id FK
    }
    horario {
        bigint id PK
        bigint curso_aula_id FK
        smallint dia_semana
        time hora_inicio
        time hora_fin
        character ambiente
    }
    usuario {
        bigint id PK
    }
    docente {
        bigint id PK
    }
    estudiante {
        bigint id PK
    }
```

## Seguimiento académico

```mermaid
erDiagram
    usuario ||--o{ archivo : "subido_por"
    curso_aula ||--o{ evaluacion : "curso_aula_id"
    subperiodo ||--o{ evaluacion : "subperiodo_id"
    tipo_evaluacion ||--o{ evaluacion : "tipo_evaluacion_id"
    usuario ||--o{ evaluacion : "creado_por"
    evaluacion ||--o{ evaluacion_material : "evaluacion_id"
    archivo ||--o{ evaluacion_material : "archivo_id"
    evaluacion ||--o{ entrega : "evaluacion_id"
    matricula ||--o{ entrega : "matricula_id"
    archivo ||--o{ entrega : "archivo_id"
    evaluacion ||--o{ nota_evaluacion : "evaluacion_id"
    matricula ||--o{ nota_evaluacion : "matricula_id"
    usuario ||--o{ nota_evaluacion : "registrado_por"
    matricula ||--o{ calificacion_periodo : "matricula_id"
    curso_aula ||--o{ calificacion_periodo : "curso_aula_id"
    subperiodo ||--o{ calificacion_periodo : "subperiodo_id"
    usuario ||--o{ calificacion_periodo : "publicado_por"
    curso_aula ||--o{ sesion_clase : "curso_aula_id"
    subperiodo ||--o{ sesion_clase : "subperiodo_id"
    usuario ||--o{ sesion_clase : "registrado_por"
    sesion_clase ||--o{ asistencia : "sesion_clase_id"
    matricula ||--o{ asistencia : "matricula_id"
    usuario ||--o{ asistencia : "registrado_por"
    usuario ||--o{ asistencia : "modificado_por"
    matricula ||--o{ incidencia : "matricula_id"
    tipo_incidencia ||--o{ incidencia : "tipo_incidencia_id"
    usuario ||--o{ incidencia : "registrado_por"
    matricula ||--o{ llamada_direccion : "matricula_id"
    incidencia ||--o{ llamada_direccion : "incidencia_id"
    usuario ||--o{ llamada_direccion : "registrado_por"
    tipo_evaluacion {
        bigint id PK
        character nombre UK
        character estado
    }
    archivo {
        bigint id PK
        character disco
        character ruta
        character nombre_original
        character tipo_mime
        integer tamano_bytes
        character hash_sha256
        bigint subido_por FK
        timestamp created_at
    }
    evaluacion {
        bigint id PK
        bigint curso_aula_id FK
        bigint subperiodo_id FK
        bigint tipo_evaluacion_id FK
        character titulo
        text indicaciones
        date fecha_asignacion
        date fecha_limite
        smallint peso
        bigint creado_por FK
        timestamp created_at
        timestamp updated_at
        boolean requiere_entrega
        character estado
        numeric puntaje_maximo
    }
    evaluacion_material {
        bigint evaluacion_id PK
        bigint archivo_id PK
    }
    entrega {
        bigint id PK
        bigint evaluacion_id FK
        bigint matricula_id FK
        bigint archivo_id FK
        character estado
        timestamp entregada_en
        boolean es_tardia
        timestamp created_at
        timestamp updated_at
    }
    nota_evaluacion {
        bigint id PK
        bigint evaluacion_id FK
        bigint matricula_id FK
        numeric nota
        character estado_entrega
        character observacion
        bigint registrado_por FK
        timestamp created_at
        timestamp updated_at
    }
    calificacion_periodo {
        bigint id PK
        bigint matricula_id FK
        bigint curso_aula_id FK
        bigint subperiodo_id FK
        numeric promedio
        character estado
        timestamp publicado_en
        bigint publicado_por FK
        timestamp cerrado_en
        timestamp created_at
        timestamp updated_at
    }
    sesion_clase {
        bigint id PK
        bigint curso_aula_id FK
        bigint subperiodo_id FK
        date fecha
        character tema
        character estado
        bigint registrado_por FK
        timestamp created_at
        timestamp updated_at
    }
    asistencia {
        bigint id PK
        bigint sesion_clase_id FK
        bigint matricula_id FK
        character estado
        character observacion
        bigint registrado_por FK
        bigint modificado_por FK
        timestamp created_at
        timestamp updated_at
    }
    tipo_incidencia {
        bigint id PK
        character nombre UK
        character descripcion
    }
    incidencia {
        bigint id PK
        bigint matricula_id FK
        bigint tipo_incidencia_id FK
        bigint registrado_por FK
        date fecha
        character gravedad
        character descripcion
        timestamp created_at
        timestamp updated_at
    }
    llamada_direccion {
        bigint id PK
        bigint matricula_id FK
        bigint incidencia_id FK
        bigint registrado_por FK
        date fecha
        character motivo
        boolean cita_apoderado
        character acuerdo
        timestamp created_at
        timestamp updated_at
    }
    usuario {
        bigint id PK
    }
    curso_aula {
        bigint id PK
    }
    subperiodo {
        bigint id PK
    }
    matricula {
        bigint id PK
    }
```

## Riesgo, alertas y notificaciones

```mermaid
erDiagram
    matricula ||--o{ prediccion_riesgo : "matricula_id"
    subperiodo ||--o{ prediccion_riesgo : "subperiodo_id"
    modelo_ml ||--o{ prediccion_riesgo : "modelo_id"
    prediccion_riesgo ||--o{ factor_riesgo : "prediccion_id"
    prediccion_riesgo ||--o{ recomendacion : "prediccion_id"
    prediccion_riesgo ||--o{ alerta_estudiantil : "prediccion_id"
    matricula ||--o{ alerta_estudiantil : "matricula_id"
    subperiodo ||--o{ alerta_estudiantil : "subperiodo_id"
    docente ||--o{ alerta_estudiantil : "responsable_docente_id"
    alerta_estudiantil ||--o{ intervencion : "alerta_id"
    usuario ||--o{ intervencion : "responsable_id"
    alerta_estudiantil ||--o{ historial_alerta : "alerta_id"
    usuario ||--o{ historial_alerta : "usuario_id"
    usuario ||--o{ notificacion : "usuario_id"
    modelo_ml {
        bigint id PK
        character nombre
        character version
        character algoritmo
        json metricas
        timestamp fecha_entrenamiento
        boolean activo
    }
    prediccion_riesgo {
        bigint id PK
        bigint matricula_id FK
        bigint subperiodo_id FK
        bigint modelo_id FK
        timestamp fecha
        numeric probabilidad
        character nivel_riesgo
        json features
        text resumen_texto
    }
    factor_riesgo {
        bigint id PK
        bigint prediccion_id FK
        character variable
        character valor
        numeric contribucion
        character descripcion
    }
    recomendacion {
        bigint id PK
        bigint prediccion_id FK
        character descripcion
        smallint prioridad
    }
    alerta_estudiantil {
        bigint id PK
        bigint prediccion_id FK
        bigint matricula_id FK
        bigint subperiodo_id FK
        bigint responsable_docente_id FK
        character estado
        character justificacion_cambio
        timestamp fecha_creacion
        timestamp fecha_cierre
    }
    intervencion {
        bigint id PK
        bigint alerta_id FK
        bigint responsable_id FK
        character tipo
        character descripcion
        date fecha
        character resultado
        timestamp created_at
    }
    historial_alerta {
        bigint id PK
        bigint alerta_id FK
        character accion
        character detalle
        bigint usuario_id FK
        timestamp fecha
    }
    alerta_administrativa {
        bigint id PK
        character tipo
        character severidad
        character titulo
        character detalle
        character entidad
        bigint entidad_id
        character clave UK
        character estado
        timestamp resuelta_en
        timestamp created_at
        timestamp updated_at
    }
    notificacion {
        bigint id PK
        bigint usuario_id FK
        character tipo
        character titulo
        character mensaje
        character enlace
        timestamp leida_en
        timestamp created_at
    }
    matricula {
        bigint id PK
    }
    subperiodo {
        bigint id PK
    }
    docente {
        bigint id PK
    }
    usuario {
        bigint id PK
    }
```


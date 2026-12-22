## Servicio de base de datos

Se eligió PostgreSQL 18. El dominio es relacional —matrículas, cursos, notas— y necesita transacciones, claves foráneas y consultas que cruzan varias tablas; una base NoSQL habría trasladado a la aplicación el trabajo de mantener la coherencia. PostgreSQL aporta además dos características que el proyecto aprovecha: los esquemas, con los que se separan los colegios, y las colaciones ICU, que permiten buscar sin distinguir tildes ni mayúsculas.

La Unidad I usó MySQL por el hosting asignado al curso. El cambio obligó a reescribir las consultas que dependían de funciones propias de ese motor, y toda la suite de pruebas volvió a ejecutarse sobre PostgreSQL.

## Modelo de datos

El esquema de cada colegio tiene 44 tablas, 76 claves foráneas y 50 restricciones CHECK. La @f:modelo presenta las tablas principales y sus relaciones; la @t:grupos-tablas las agrupa por área.

![Modelo de datos: tablas principales y sus relaciones](diagramas/modelo-datos.png){modelo ancho=15.9}
Nota: Elaboración propia, a partir de la base implementada. El diccionario completo está en `base-datos/diccionario_datos.xlsx`.

Tabla (grupos-tablas): Tablas del esquema de un colegio por área
Anchos: 1.6,5.6
| Área | Tablas |
|---|---|
| Seguridad | `rol`, `usuario`, `auditoria`, `recuperacion_password`, `captcha_desafio`, `uso_prediccion` |
| Personas | `persona`, `personal_administrativo`, `docente`, `estudiante`, `apoderado` |
| Configuración | `institucion`, `escala_literal` |
| Estructura académica | `periodo_academico`, `subperiodo`, `grado`, `seccion`, `aula`, `coordinacion`, `matricula`, `asignatura`, `curso_aula`, `horario` |
| Seguimiento académico | `tipo_evaluacion`, `archivo`, `evaluacion`, `evaluacion_material`, `entrega`, `nota_evaluacion`, `calificacion_periodo`, `sesion_clase`, `asistencia`, `tipo_incidencia`, `incidencia`, `llamada_direccion` |
| Riesgo y avisos | `modelo_ml`, `prediccion_riesgo`, `factor_riesgo`, `recomendacion`, `alerta_estudiantil`, `intervencion`, `historial_alerta`, `alerta_administrativa`, `notificacion` |

Dos tablas son nuevas respecto de la Unidad I: `llamada_direccion`, con el motivo, el acuerdo y la cita al apoderado, y `uso_prediccion`, con las predicciones consumidas en el mes. En la versión Cloud existe además el esquema `plataforma`, propiedad del servicio de suscripciones, con seis tablas: `plan`, `colegio`, `compra`, `invitacion`, `solicitud` y `evento`.

## Datos de demostración

Los datos provienen del SQL que preparó el grupo con la estructura de la Institución Educativa Privada El Señor es mi Pastor: 535 estudiantes, 24 aulas y tres años lectivos. **Son sintéticos.** El equipo agregó incidencias y llamadas a Dirección con un generador que puede volver a ejecutarse, y reemplazó los nombres de los docentes por otros ficticios antes de publicar el repositorio.

## Almacenamiento de archivos

Los logos, los materiales y las entregas se envían al servicio de archivos. En la base solo quedan el nombre, el tipo, el tamaño y la clave del objeto, de modo que no se guardan archivos binarios en tablas relacionales. En Amazon S3 cada colegio tiene su propio prefijo dentro de un bucket privado.

La plantilla de AWS CloudFormation define el bucket con acceso público bloqueado, cifrado, versiones y una regla que rechaza cualquier petición sin HTTPS:

```
# despliegue/aws/plantilla.yaml (fragmento)
Archivos:
  Type: AWS::S3::Bucket
  Properties:
    PublicAccessBlockConfiguration: { BlockPublicAcls: true,
      BlockPublicPolicy: true, IgnorePublicAcls: true,
      RestrictPublicBuckets: true }
    VersioningConfiguration: { Status: Enabled }
    LifecycleConfiguration:
      Rules:
        - { Id: versiones, Status: Enabled,
            NoncurrentVersionExpiration: { NoncurrentDays: 30 } }
```

## Respaldo y retención

La @t:respaldo describe la política de cada versión.

Tabla (respaldo): Política de respaldo y retención
Anchos: 1.6,2.8,3
| Qué se protege | Versión web | Versión Cloud |
|---|---|---|
| Base de datos | `pg_dump` diario a las 2:15 a. m., con 7 días de conservación. Cada respaldo se verifica al crearlo | Copia automática diaria de Cloud SQL, 7 copias y recuperación a un momento exacto |
| Archivos | Copia comprimida junto con la base | Versiones de S3: un archivo borrado se recupera durante 30 días |
| Copia fuera del servidor | Opcional en S3, durante 90 días | La base y los archivos están en proveedores distintos |
| Colegio que deja el servicio | No aplica | 40 días para renovar o exportar, con avisos a los 7 días y a 1 día del borrado |
| Exportación | Respaldo desde el panel | El administrador descarga sus datos cuando quiera |

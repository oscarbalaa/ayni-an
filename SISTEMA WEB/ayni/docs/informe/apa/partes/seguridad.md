## Identidad, roles y sesiones

El control de acceso se basa en roles (Sandhu et al., 1996): administrador, docente —con tutoría o coordinación— y estudiante. Cada ruta exige su rol y cada consulta limita además lo que esa persona puede ver, de modo que un docente solo accede a sus cursos o a su tutoría. Una prueba recorre todas las rutas registradas y falla si aparece alguna sin protección.

Las contraseñas se guardan con bcrypt y siguen una política por rol. El ingreso requiere un captcha propio, la cuenta se bloquea tras cinco intentos fallidos y la sesión vence tras una hora sin actividad.

## Protección de los servicios y de los datos

La @t:controles resume los controles aplicados a los servicios, la red, los archivos y los datos personales.

Tabla (controles): Controles de seguridad por ámbito
Anchos: 1.6,6
| Ámbito | Control aplicado |
|---|---|
| Entre colegios | Un esquema por colegio. Un token de un colegio no sirve en otro, porque se busca en el esquema del colegio de la petición |
| Entre servicios | Clave interna comparada en tiempo constante. En Google Cloud, además, los servicios de IA, suscripciones y archivos son privados y solo los invocan las cuentas autorizadas |
| Transporte | HTTPS en todos los puntos públicos: certificado administrado en Cloud Run y Let's Encrypt con Coolify en el VPS. El tráfico entre Google Cloud y S3 también va por HTTPS |
| Archivos | Bucket privado: una petición anónima recibe 403. El tipo se valida por el contenido y no por el nombre. Se descargan a través del académico, que comprueba el permiso |
| Contenedores | Servicios de Python sin privilegios; en Kubernetes, además, con el sistema de archivos de solo lectura |
| Red del VPS | AYNI tiene red propia y no publica puertos. PostgreSQL queda en la red interna |
| Entradas | Validación en el navegador y en el servidor, y consultas parametrizadas. Las pruebas incluyen siete ataques típicos de inyección SQL en los buscadores |
| Pagos | Simulados: la aplicación no pide ni guarda datos de tarjetas |
| Datos de menores | Los datos de demostración son sintéticos. Los registros no contienen nombres ni documentos. Se siguen los principios de la Ley N.° 29733 (Congreso de la República del Perú, 2011) |

## Cuentas de servicio y permisos mínimos

Cada componente se ejecuta con una identidad propia que solo puede hacer lo que necesita (@t:cuentas). Si alguien comprometiera el servicio de IA, por ejemplo, obtendría una identidad que no puede conectarse a la base de datos.

Tabla (cuentas): Identidades de ejecución y permisos
Anchos: 1.9,5.6
| Identidad | Permisos |
|---|---|
| `ayni-academico` | Invocar los servicios de IA, suscripciones y archivos, conectarse a Cloud SQL y leer sus propios secretos |
| `ayni-suscripciones` | Conectarse a Cloud SQL y leer sus secretos |
| `ayni-ia` | Leer la clave interna. Nada más |
| `ayni-archivos` | Leer la clave interna y presentar su identidad ante AWS |
| `ayni-tareas` | Invocar la tarea diaria del servicio de suscripciones |
| Rol de AWS `ayni-archivos-google` | Listar, leer, escribir y borrar objetos de un solo bucket. Solo lo usa la cuenta `ayni-archivos` |

## Gestión de secretos

Los secretos se generan durante el despliegue y se guardan en Secret Manager en Google Cloud y en Coolify en el VPS. Para AWS no hay secretos: el acceso usa credenciales temporales. Ninguno está en el repositorio. Antes de publicar el código se buscaron las claves reales del equipo en todos los archivos que se iban a subir, incluidos los documentos de Word, PDF y Excel, y no se encontró ninguna.

El guion de Google Cloud concede a cada cuenta el acceso a cada secreto por separado, en lugar de un permiso general sobre todos:

```
# despliegue/gcp/desplegar.sh (fragmento)
dar_secreto() { gcloud secrets add-iam-policy-binding "$2" \
    --member "$(sa "$1")" --role roles/secretmanager.secretAccessor; }
for c in academico ia suscripciones archivos; do
    dar_secreto "$c" ayni-clave-interna
done
dar_secreto academico ayni-app-key
dar_secreto academico ayni-bd-clave
```

## Riesgo aceptado

Laravel 10 ya no recibe parches de seguridad. Se mantiene porque el curso fijó PHP 8.1 en la primera unidad. Los avisos conocidos se mitigan evitando las funciones afectadas, como se detalla en `docs/seguridad.md`. La primera mejora posterior al curso es subir a una versión vigente de PHP y de Laravel, algo que los contenedores facilitan porque el entorno ya no depende del hosting.

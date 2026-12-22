| Control | Cómo se aplica |
|---|---|
| Identidad de personas | Contraseñas con bcrypt, política por rol, captcha propio, bloqueo tras 5 intentos, sesión de 1 hora sin actividad |
| Roles | Administrador, docente (con tutoría o coordinación) y estudiante. Cada ruta exige su rol y cada consulta limita lo que esa persona puede ver |
| Separación entre colegios | Un esquema por colegio. Un token de un colegio no sirve en otro: se busca en el esquema del colegio de la petición |
| Entre servicios | Clave interna comparada en tiempo constante. En Google Cloud, además, IA y suscripciones son privados: solo la cuenta de servicio autorizada puede invocarlos |
| Cuentas de servicio | Una por servicio, con lo mínimo: `ayni-academico` (invocar servicios, conectarse a Cloud SQL, leer sus secretos), `ayni-suscripciones` (Cloud SQL y sus secretos), `ayni-ia` (solo la clave interna), `ayni-tareas` (invocar la tarea diaria) |
| Rol de Lambda | Solo leer, escribir y borrar objetos de su bucket |
| Secretos | Secret Manager en Google Cloud, parámetro oculto en CloudFormation, archivo `.env.vps` con permiso 600 en el VPS. Ninguno en el repositorio |
| HTTPS | Certificado administrado en Cloud Run y Lambda; Let's Encrypt automático con Caddy en el VPS. El bucket rechaza peticiones sin cifrado |
| Archivos | Bucket privado y cifrado. Se valida el tipo por su contenido, no por su nombre, y el tamaño. Se descargan siempre a través del académico, que comprueba el permiso |
| Contenedores | Servicios de Python sin privilegios; en Kubernetes, además, con el sistema de archivos de solo lectura |
| Red del VPS | Cortafuegos con solo SSH, 80 y 443. PostgreSQL no se publica |
| Pagos | Simulados: la aplicación no pide ni guarda datos de tarjetas |
| Datos de menores | Los datos de demostración son sintéticos. Los registros no contienen nombres ni documentos. Se siguen los principios de la Ley 29733 |

**Riesgo aceptado.** Laravel 10 ya no recibe parches. Se mantiene porque el curso fijó PHP 8.1. Los avisos conocidos y su mitigación están en `docs/seguridad.md`; la primera mejora posterior al curso es subir a PHP 8.4 y a la versión vigente de Laravel.

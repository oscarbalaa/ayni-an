## Servicios y responsabilidades

La aplicación se compone de cuatro servicios. La @t:servicios indica qué hace cada uno, qué datos gestiona y de quién depende. Tres de ellos se escribieron en Python con FastAPI, que genera la documentación OpenAPI a partir del propio código; el servicio académico conserva Laravel 10, con el que se construyó la Unidad I.

Tabla (servicios): Responsabilidad, datos y dependencias de cada servicio
Anchos: 1.35,2.6,2.1,1.6,1.4
| Servicio | Responsabilidad | Datos que gestiona | Tecnología | Depende de |
|---|---|---|---|---|
| Académico (`backend`, `frontend`) | Usuarios, estructura académica, matrículas, asistencia, notas, incidencias, llamadas a Dirección, alertas y reportes. Es el punto de entrada | Esquema de cada colegio: 44 tablas | Laravel 10, PHP 8.1 y React 19 | Los otros tres |
| Inteligencia artificial (`servicios/ia`) | Estimar el riesgo de cada estudiante y explicar los factores | Ninguno: solo su modelo, en `modelo.json` | Python 3.13 y FastAPI | Nadie |
| Archivos (`servicios/archivos`) | Guardar, entregar, medir y borrar logos, materiales y entregas | Objetos en S3 o en un volumen | Python 3.13 y FastAPI | Almacenamiento |
| Suscripciones (`servicios/suscripciones`) | Planes, registro, compra simulada, invitaciones, vencimiento y borrado. Solo en la versión Cloud | Esquema `plataforma`: 6 tablas | Python 3.13 y FastAPI | Académico y correo |

## Justificación de la separación

**Inteligencia artificial.** Usa otro lenguaje y otras bibliotecas, consume procesador en momentos puntuales y cambia cuando se vuelve a entrenar el modelo, no cuando cambia el sistema. Separarla permitió, además, cumplir una exigencia de privacidad: como el servicio no tiene acceso a la base de datos, no puede leer el nombre de ningún estudiante aunque tuviera un error.

**Archivos.** Un contenedor de Cloud Run no conserva su disco entre una instancia y otra, de modo que los archivos debían salir de la aplicación. Al encapsularlos en un servicio, el resto del sistema ignora si se guardan en una carpeta o en Amazon S3. Es también el componente que se ejecuta en la segunda nube, porque su interfaz es pequeña y estable.

**Suscripciones.** Solo existe en la versión Cloud. Separarla evita que la versión web cargue código de planes y pagos, y mantiene los datos comerciales lejos de los académicos.

**Académico.** La asistencia, las notas, las matrículas y las alertas comparten transacciones y reglas. Dividirlas habría obligado a coordinar transacciones distribuidas sin ningún beneficio para el colegio, que es la situación contra la que previene Newman (2021). Por eso permanecen juntas.

## Estructura interna de los servicios de Python

Los tres servicios comparten un módulo, `servicios/comun`, que resuelve una sola vez lo que se repite: la verificación de la clave interna, el registro en formato JSON, las métricas, el manejo de errores y las rutas de estado. La comparación de la clave se hace en tiempo constante, para que la duración de la respuesta no revele cuántos caracteres coinciden:

```
# servicios/comun/base.py
def clave_interna(x_ayni_clave: str = Header(default="")) -> None:
    """Solo el servicio académico conoce esta clave."""
    esperada = os.environ.get("AYNI_CLAVE_INTERNA", "")
    if not esperada or not hmac.compare_digest(
            x_ayni_clave.encode(), esperada.encode()):
        raise HTTPException(401, "Clave interna no válida.")
```

Un servicio sin clave configurada rechaza todas las peticiones. Se prefirió ese comportamiento a aceptar llamadas sin verificar, porque un olvido en el despliegue se nota de inmediato y no deja una puerta abierta.

## Comportamiento ante fallas

Distribuir una aplicación implica aceptar que alguna de sus partes estará caída en algún momento. La @t:fallas describe qué ocurre en cada caso. El criterio fue que ninguna falla de un servicio auxiliar impida registrar asistencia o notas, que es el trabajo diario del docente.

Tabla (fallas): Respuesta de AYNI cuando falla un servicio
Anchos: 1.8,3.4,2.2
| Falla | Respuesta del sistema | Efecto para el usuario |
|---|---|---|
| La IA no responde o supera el tiempo límite | El riesgo se calcula con el motor de reglas de la Unidad I y se registra qué método se usó | La alerta aparece igual, con las reglas como explicación |
| El servicio de archivos no responde | La subida o la descarga informa el problema; no se guarda una referencia a un archivo que no existe | No puede adjuntar; lo demás funciona |
| El servicio de suscripciones no responde | Se usa el último estado conocido del plan | Ninguno: el colegio no queda bloqueado |
| Llega una petición sin clave interna | Responde 401 sin procesar nada | Ninguno: es un acceso no autorizado |
| La base de datos no responde | Responde 503 y la ruta de estado lo informa | Mensaje de servicio no disponible |

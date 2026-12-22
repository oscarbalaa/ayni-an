| Servicio | Responsabilidad | Datos que gestiona | Tecnología | Depende de |
|---|---|---|---|---|
| **Académico** (`backend`, `frontend`) | Usuarios, estructura académica, matrículas, asistencia, notas, incidencias, alertas, reportes. Punto de entrada | Esquema de cada colegio (44 tablas) | Laravel 10, PHP 8.1, React 19 | Los otros tres |
| **IA** (`servicios/ia`) | Estimar el riesgo de cada estudiante y explicar los factores | Ninguno: solo su modelo (`modelo.json`) | Python 3.13, FastAPI | Nadie |
| **Archivos** (`servicios/archivos`) | Guardar, entregar, medir y borrar logos, materiales y entregas | Objetos en S3 o en un volumen | Python 3.13, FastAPI | Almacenamiento |
| **Suscripciones** (`servicios/suscripciones`), solo Cloud | Planes, registro, compra simulada, invitaciones, vencimiento y borrado | Esquema `plataforma` (6 tablas) | Python 3.13, FastAPI | Académico, correo |

**Por qué se separaron así:**

- **IA:** usa otro lenguaje y otras bibliotecas, consume CPU a ratos y cambia cuando se reentrena, no cuando cambia el sistema. Si se cae, AYNI sigue trabajando con las reglas de la Unidad I.
- **Archivos:** permite cambiar dónde se guardan (carpeta o S3) sin tocar el sistema. Es el componente que se ejecuta en la segunda nube.
- **Suscripciones:** solo existe en la versión Cloud. Separarla evita que la versión web cargue con código de planes y pagos, y aísla los datos comerciales de los académicos.
- **Académico:** asistencia, notas y matrículas comparten transacciones y reglas. Partirlas habría creado transacciones distribuidas sin ningún beneficio para el colegio.

**Qué pasa cuando un servicio falla:**

| Falla | Respuesta de AYNI |
|---|---|
| IA no responde o tarda | El riesgo se calcula con el motor de reglas; la alerta indica qué método se usó |
| Archivos no responde | La subida o descarga informa el problema; el resto sigue funcionando |
| Suscripciones no responde | Se usa el último estado conocido del plan, así un colegio no queda bloqueado |
| Un servicio recibe una petición sin clave interna | Responde 401 sin procesar nada |

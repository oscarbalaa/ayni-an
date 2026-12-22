AYNI tiene un solo código y dos versiones, que se eligen con la variable `AYNI_MODO`:

| | Versión web | Versión Cloud |
|---|---|---|
| Para quién | Un colegio que administra su propio servidor | Varios colegios que contratan un plan |
| Dónde corre | VPS Hostinger KVM 1 (São Paulo) con Docker Compose | Google Cloud (principal) y AWS (archivos) |
| Microservicios | Académico, IA y archivos | Académico, IA, archivos y suscripciones |
| Datos | PostgreSQL 18 en un contenedor, un esquema | Cloud SQL para PostgreSQL 18, un esquema por colegio |
| Archivos | Volumen del VPS | Bucket privado de Amazon S3 |
| Planes y pagos | No tiene | Gratis, Esencial, Académico e Institucional; pago simulado |
| Identidad del colegio | Configurable | Configurable, distinta en cada colegio |

![Arquitectura de la versión Cloud: Google Cloud es la nube principal y AWS guarda los archivos](diagramas/arquitectura-nube.png)

![Arquitectura de la versión web en el VPS](diagramas/arquitectura-web.png)

**Punto de entrada único.** El navegador solo habla con el servicio académico, que sirve la aplicación React y la API `/api/v1`. Ese servicio valida la sesión, el rol y el colegio, y recién entonces llama a los demás. Cumple el papel de API Gateway, de modo que no se agregó un componente aparte.

**Comunicación.** Es síncrona, por HTTP y JSON, con tiempo límite. No hay colas: el cálculo de riesgo de un colegio entero cabe en una petición, y la única tarea programada es el aviso de vencimientos, que ejecuta Cloud Scheduler una vez al día.

**Un esquema por colegio.** En la versión Cloud cada colegio vive en su propio esquema de PostgreSQL (`c_<código>`). El código viaja en la cabecera `X-Colegio`, un middleware fija el esquema antes de cualquier consulta y ninguna consulta de la aplicación menciona otro. Frente a una columna `colegio_id` en cada tabla, un filtro olvidado no puede mostrar datos ajenos; frente a una base por colegio, el costo es menor. El límite conocido es la cantidad de esquemas: con cientos de colegios convendría repartirlos en varias instancias.

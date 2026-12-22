## Estrategia y resultado general

Las pruebas automáticas se ejecutan en contenedores, con PostgreSQL 18 y con los servicios reales, tanto en la computadora de cada integrante como en GitHub Actions. La @t:suites presenta el resultado de la última corrida completa, del 22 de diciembre de 2026.

Tabla (suites): Resultado de las pruebas automáticas
Anchos: 2.4,3,1,1,1
| Conjunto | Qué comprueba | Aprobadas | Fallidas | Omitidas |
|---|---|---|---|---|
| API, validaciones y reglas (Pest) | Servicio académico con PostgreSQL | 584 | 0 | 0 |
| Microservicios (pytest) | IA, archivos y suscripciones | 28 | 0 | 0 |
| Componentes (Vitest) | Pantallas y validaciones de React | 229 | 0 | 0 |
| Punta a punta, versión web (Playwright) | Navegador de computadora y de celular | 227 | 0 | 29 |
| Punta a punta, versión Cloud (Playwright) | Planes, compra simulada, correo y activación | 6 | 0 | 2 |
| Panel de control (Pester) | Encendido, reportes y credenciales | 15 | 0 | 0 |
| **Total** | | **1 089** | **0** | **31** |
Nota: Elaboración propia, a partir de los reportes JUnit guardados en `reportes/actual`. Después de esta corrida se optimizó el inicio del administrador y se repitieron las pruebas de la API, pero no las de punta a punta.

Las 31 pruebas omitidas son casos que modifican datos y que solo se ejecutan en la vista de computadora, para no repetir el mismo cambio desde el celular. Una prueba adicional, `respaldo.test.sh`, crea un respaldo, altera la base, la restaura y comprueba que quede como estaba.

La Unidad I cerró con 667 pruebas. El aumento corresponde a los servicios nuevos, a la separación de colegios y a la verificación de que las consultas reescritas para PostgreSQL devuelven lo mismo que antes.

## Integración entre servicios

La @t:integracion reúne los casos que comprueban la comunicación entre servicios, tanto cuando todo funciona como cuando falta alguno.

Tabla (integracion): Casos de integración entre servicios
Anchos: 0.8,2.8,3.4,1.1
| Código | Caso | Resultado esperado | Estado |
|---|---|---|---|
| CI-01 | Registrar una llamada a Dirección y recalcular el riesgo | El académico consulta a la IA y guarda la versión del modelo | Aprobado |
| CI-02 | Detener el servicio de IA y recalcular | Responde 200, usa las reglas y lo deja en el registro | Aprobado |
| CI-03 | Enviar a la IA un campo no previsto, como un nombre | 422; no se procesa ningún estudiante del bloque | Aprobado |
| CI-04 | Llamar a un microservicio sin la clave interna | 401 | Aprobado |
| CI-05 | Subir un archivo y descargarlo | El contenido es idéntico | Aprobado |
| CI-06 | Comprar un plan y activar el acceso | Suscripciones crea el colegio en el académico y envía el correo | Aprobado |
| CI-07 | Usar el token de un colegio en otro | 401 | Aprobado |
| CI-08 | Repetir el enlace de activación | Se rechaza: es de un solo uso | Aprobado |

## Peticiones y respuestas observadas

La @t:peticiones contiene respuestas tomadas del sistema en ejecución, con el tiempo que tardó cada una en el equipo de desarrollo. El registro completo está en `docs/informe/evidencias/api.txt`.

Tabla (peticiones): Peticiones de comprobación y tiempo de respuesta
Anchos: 3.2,2.6,1.6,0.9
| Petición | Situación | Respuesta | Tiempo (s) |
|---|---|---|---|
| `POST /api/v1/auth/ingresar` | Datos correctos | 200, con el token | 0,398 |
| `GET /api/v1/admin/estudiantes` | Sin token | 401 | 0,156 |
| `GET /api/v1/admin/usuarios` | Con el token de un docente | 403 | 0,198 |
| `POST /api/v1/admin/llamadas` | Motivo corto y sin estudiante | 422, con un mensaje por campo | 0,276 |
| `GET /api/v1/admin/estudiantes?buscar=…` | Con permiso | 200, con la lista | 0,189 |
| `GET /api/v1/admin/no-existe` | Ruta inexistente | 404 | 0,033 |
Nota: Elaboración propia. Tiempos de una sola petición en local; la medición con carga se trata aparte.

Las pruebas se repiten con la opción 10 del panel de control o, por separado, con los perfiles de Docker Compose:

```
docker compose --profile pruebas run --rm pruebas-backend
docker compose --profile pruebas run --rm pruebas-servicios
docker compose --profile pruebas run --rm pruebas-frontend
docker compose --profile pruebas run --rm pruebas-e2e
```

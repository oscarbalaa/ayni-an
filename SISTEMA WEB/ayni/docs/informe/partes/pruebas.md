Resultado de la última corrida completa (22/12/2026), en los contenedores de prueba del repositorio:

| Conjunto | Qué comprueba | Aprobadas | Fallidas | Omitidas |
|---|---|---|---|---|
| API, validaciones y reglas (Pest) | Servicio académico con PostgreSQL | 584 | 0 | 0 |
| Microservicios (pytest) | IA, archivos y suscripciones | 28 | 0 | 0 |
| Componentes (Vitest) | Pantallas y validaciones de React | 229 | 0 | 0 |
| De punta a punta, versión web (Playwright) | Navegador de PC y de celular | 227 | 0 | 29 |
| De punta a punta, versión Cloud (Playwright) | Planes, compra simulada, correo y activación | 6 | 0 | 2 |
| Panel de control (Pester) | Encendido, reportes y credenciales | 15 | 0 | 0 |
| **Total** | | **1 089** | **0** | **31** |

Las omitidas son casos que cambian datos y solo se ejecutan en la vista de PC, para no repetir el mismo cambio desde el celular. Además, `respaldo.test.sh` crea un respaldo, cambia la base, la restaura y comprueba que queda como estaba.

**Cómo se repiten:** opción 10 del panel (`1. INICIO/AYNI.bat` o `AYNI.sh`), o en GitHub Actions con cada cambio. La relación entre requisitos y pruebas está en `docs/trazabilidad.md`.

**Integración entre servicios.** El flujo principal se probó con los servicios reales y también cuando uno falta:

| Caso | Resultado esperado | Resultado obtenido |
|---|---|---|
| Registrar una llamada a Dirección y recalcular el riesgo | El académico consulta a la IA y guarda la versión del modelo | Aprobado |
| Detener el servicio de IA y recalcular | Responde 200, usa las reglas y lo deja en el registro | Aprobado |
| Comprar un plan y activar el acceso | Suscripciones crea el colegio en el académico y envía el correo | Aprobado |
| Usar el token de un colegio en otro | 401 | Aprobado |
| Repetir el enlace de activación | Se rechaza: es de un solo uso | Aprobado |

Ejemplos de petición y respuesta, tomados del sistema en ejecución:

| Petición | Situación | Código |
|---|---|---|
| `POST /api/v1/auth/ingresar` | Datos correctos | 200 |
| `GET /api/v1/admin/estudiantes` | Sin token | 401 |
| `GET /api/v1/admin/usuarios` | Con el token de un docente | 403 |
| `POST /api/v1/admin/llamadas` | Motivo muy corto y sin estudiante | 422, con un mensaje por campo |
| `GET /api/v1/admin/no-existe` | Ruta que no existe | 404 |

Las respuestas completas están en `docs/informe/evidencias/api.txt`.

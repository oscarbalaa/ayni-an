El contrato completo está en `docs/api`, en formato OpenAPI 3.1: `academico.json` (163 operaciones, generado desde las rutas y sus validaciones con `php artisan ayni:openapi`), `ia.json`, `archivos.json` y `suscripciones.json` (generados por FastAPI). Se abren en Swagger UI con:

```bash
docker compose --profile docs up -d swagger     # http://localhost:8090
```

También se pueden importar en Postman o Insomnia. La siguiente tabla resume las operaciones que participan en los flujos principales.

| Servicio | Método y ruta | Autenticación | Función |
|---|---|---|---|
| Académico | `POST /api/v1/auth/ingresar` | Captcha | Iniciar sesión; devuelve el token |
| Académico | `GET /api/v1/institucion` | Pública | Nombre, logo, contacto, misión e idioma del colegio |
| Académico | `POST /api/v1/docente/llamadas` | Docente | Registrar una llamada a Dirección |
| Académico | `POST /api/v1/admin/riesgo/recalcular` | Administrador | Recalcular el riesgo con la IA |
| Académico | `GET /api/v1/admin/alertas` | Administrador | Alertas con probabilidad y factores |
| IA | `POST /v1/predicciones` | Clave interna | Evaluar hasta 2 000 estudiantes |
| IA | `GET /v1/modelo` | Clave interna | Ficha del modelo activo |
| Archivos | `PUT`, `GET` y `DELETE /v1/archivos/{colegio}/{clave}` | Clave interna | Guardar, entregar y borrar un archivo |
| Archivos | `GET /v1/uso/{colegio}` | Clave interna | Espacio usado |
| Suscripciones | `POST /v1/registros` | Clave interna | Pedir una cuenta de exploración |
| Suscripciones | `POST /v1/compras/{clave}/pago-simulado` | Clave interna | Resultado de la pasarela de prueba |
| Todos | `GET /salud`, `GET /metricas` (académico: `GET /api/v1/health`) | Pública | Estado y métricas |

**Cabeceras.** `Authorization: Bearer <token>` para las personas; `X-Ayni-Clave` entre servicios; `X-Colegio` con el código del colegio en la versión Cloud; `X-Request-ID`, un identificador que se repite en los registros de todos los servicios que atendieron la misma petición.

**Ejemplo: evaluar a un estudiante.** El servicio académico envía solo números y una referencia sin significado fuera del sistema:

```json
POST /v1/predicciones
{ "estudiantes": [ { "ref": "118", "semana": 5, "asistencia": 78.5, "promedio": 10.2,
    "incidencias": 2, "gravedad_conducta": 5, "llamadas_direccion": 1, "citas_apoderado": 0 } ] }
```

Si alguien agregara un nombre o un DNI, el servicio lo rechazaría con 422, porque no acepta campos fuera del contrato.

**Errores.** Siempre JSON, en español, con `mensaje` y, si aplica, `errores` por campo:

| Código | Cuándo |
|---|---|
| 400 y 422 | Datos no válidos; `errores` indica el campo. También cuando se alcanza un límite del plan (`limite_plan`) |
| 401 | Sesión vencida o clave interna incorrecta |
| 403 | El rol no tiene permiso, o el plan venció (`plan_vencido`) |
| 404 | El recurso o el colegio no existe |
| 409 | La operación ya se hizo, por ejemplo activar dos veces una invitación |
| 410 | El espacio del colegio fue eliminado |
| 429 | Demasiadas peticiones |
| 502 y 503 | Un servicio o la base de datos no responde |

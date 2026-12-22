## Documentación del contrato

El contrato completo de los cuatro servicios está en la carpeta `docs/api` del repositorio, en formato OpenAPI 3.1. El del servicio académico describe 163 operaciones y se genera desde las rutas y sus reglas de validación con la orden `php artisan ayni:openapi`; los de los servicios de Python los produce FastAPI. Generar el contrato en lugar de escribirlo a mano garantiza que coincida con lo que el sistema hace. La @t:operaciones presenta su distribución.

Tabla (operaciones): Operaciones de la API académica por método HTTP
| Método | Operaciones | Uso |
|---|---|---|
| GET | 74 | Consultar y descargar |
| POST | 55 | Crear registros y ejecutar acciones |
| PUT | 18 | Reemplazar un recurso completo |
| DELETE | 14 | Eliminar o anular |
| PATCH | 2 | Cambiar una parte de un recurso |
| **Total** | **163** | |

Los contratos se consultan con Swagger UI, incluido en el entorno de desarrollo, y pueden importarse en Postman o Insomnia. La @f:swagger muestra el del servicio académico.

```
docker compose --profile docs up -d swagger     # http://localhost:8090
```

![Contrato del servicio académico en Swagger UI](evidencias/swagger.png){swagger ancho=13.5}
Nota: Captura del sistema en ejecución.

## Rutas principales

La @t:rutas reúne las operaciones que intervienen en los flujos principales. Las rutas llevan la versión (`v1`) para poder publicar cambios incompatibles sin interrumpir a los clientes existentes.

Tabla (rutas): Operaciones que participan en los flujos principales
Anchos: 1.2,3.3,1.4,3
| Servicio | Método y ruta | Autenticación | Función |
|---|---|---|---|
| Académico | `POST /api/v1/auth/ingresar` | Captcha | Iniciar sesión; devuelve el token |
| Académico | `GET /api/v1/institucion` | Pública | Nombre, logo, contacto, misión e idioma del colegio |
| Académico | `POST /api/v1/docente/llamadas` | Docente | Registrar una llamada a Dirección |
| Académico | `POST /api/v1/admin/riesgo/recalcular` | Administrador | Recalcular el riesgo con la IA |
| Académico | `GET /api/v1/admin/alertas` | Administrador | Alertas con probabilidad y factores |
| IA | `POST /v1/predicciones` | Clave interna | Evaluar hasta 2 000 estudiantes |
| IA | `GET /v1/modelo` | Clave interna | Ficha del modelo activo |
| Archivos | `PUT /v1/archivos/{colegio}/{clave}` | Clave interna | Guardar un archivo |
| Archivos | `GET /v1/archivos/{colegio}/{clave}` | Clave interna | Entregar un archivo |
| Archivos | `GET /v1/uso/{colegio}` | Clave interna | Espacio usado por un colegio |
| Suscripciones | `POST /v1/registros` | Clave interna | Pedir una cuenta de exploración |
| Suscripciones | `POST /v1/compras/{clave}/pago-simulado` | Clave interna | Resultado de la pasarela de prueba |
| Todos | `GET /salud` y `GET /metricas` | Pública | Estado y métricas; en el académico, `GET /api/v1/health` |

## Autenticación y cabeceras

Las personas se autentican con un token de Laravel Sanctum que se envía en la cabecera `Authorization` y vence tras una hora sin actividad. Los servicios se autentican entre sí con una clave compartida. La @t:cabeceras describe las cabeceras propias del contrato.

Tabla (cabeceras): Cabeceras del contrato
Anchos: 2,1.6,4
| Cabecera | Quién la envía | Para qué sirve |
|---|---|---|
| `Authorization: Bearer <token>` | Navegador | Identificar a la persona y su rol |
| `X-Colegio` | Navegador, solo en la versión Cloud | Indicar el colegio; determina el esquema de la base de datos |
| `X-Ayni-Clave` | Servicio académico | Probar que la llamada viene de otro servicio de AYNI |
| `X-Request-ID` | Cualquiera; si falta, se genera | Seguir una misma operación en los registros de todos los servicios |

## Ejemplo de petición y respuesta

Para evaluar a un estudiante, el servicio académico envía valores numéricos y una referencia que no significa nada fuera del sistema:

```
POST /v1/predicciones
X-Ayni-Clave: ********
{ "estudiantes": [
    { "ref": "118", "semana": 5, "asistencia": 78.5, "promedio": 10.2,
      "incidencias": 2, "gravedad_conducta": 5,
      "llamadas_direccion": 1, "citas_apoderado": 0 } ] }
```

La respuesta contiene la versión del modelo, la probabilidad, el nivel y la contribución de cada factor. Si una petición incluyera un nombre o un DNI, el servicio la rechazaría con el código 422, porque su esquema no admite campos desconocidos:

```
# servicios/ia/app/main.py
class Senales(BaseModel):
    # así nunca entra un nombre o un DNI por error
    model_config = ConfigDict(extra="forbid")
    ref: str = Field(max_length=64)
    semana: float = Field(ge=1, le=20)
    asistencia: float | None = Field(None, ge=0, le=100)
    promedio: float | None = Field(None, ge=0, le=20)
```

## Códigos de respuesta y errores

Los errores siempre son JSON, están en español y traen un campo `mensaje`; cuando el problema está en los datos, `errores` indica cada campo. La @t:codigos detalla los códigos utilizados. Un ejemplo real, obtenido al registrar una llamada con datos incompletos, es el siguiente:

```
POST /api/v1/admin/llamadas  {"motivo":"corto"}      → HTTP 422
{ "mensaje": "Los datos enviados no son válidos.",
  "errores": { "matricula_id": ["Elige al estudiante."],
               "fecha": ["Ingresa una fecha válida."],
               "motivo": ["Describe el motivo en 10 a 300 caracteres."] } }
```

Tabla (codigos): Códigos de respuesta y situaciones en que se usan
Anchos: 1,6
| Código | Situación |
|---|---|
| 200, 201, 202 y 204 | Consulta correcta, recurso creado, solicitud aceptada y borrado sin contenido |
| 401 | Sesión vencida o clave interna incorrecta |
| 403 | El rol no tiene permiso, o el plan venció (`plan_vencido`) |
| 404 | El recurso o el colegio no existe |
| 409 | La operación ya se hizo; por ejemplo, activar dos veces una invitación |
| 410 | El espacio del colegio fue eliminado |
| 413 | El archivo supera el tamaño permitido |
| 422 | Datos no válidos, con el detalle por campo; también cuando se alcanza un límite del plan |
| 429 | Demasiadas peticiones |
| 502 y 503 | Un servicio o la base de datos no responde |

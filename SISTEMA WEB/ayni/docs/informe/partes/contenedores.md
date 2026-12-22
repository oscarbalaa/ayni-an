| Imagen | Dockerfile | Base | Puerto | Usuario |
|---|---|---|---|---|
| `academico` | `docker/app/Dockerfile` (varias etapas: compila React, instala Composer y copia el resultado) | `php:8.1-apache-bookworm` | 80 | Apache atiende como `www-data` |
| `ia` | `servicios/ia/Dockerfile` | `python:3.13-slim` | 8080 | `10001`, sin privilegios |
| `archivos` | `servicios/archivos/Dockerfile` (incluye el adaptador de AWS Lambda) | `python:3.13-slim` | 8080 | `10001`, sin privilegios |
| `suscripciones` | `servicios/suscripciones/Dockerfile` | `python:3.13-slim` | 8080 | `10001`, sin privilegios |

Todas traen `HEALTHCHECK`, no contienen secretos y se configuran con variables de entorno. La misma imagen corre en la PC, en el VPS, en Cloud Run y en Kubernetes; la de archivos corre además en AWS Lambda.

| Archivo de Compose | Para qué |
|---|---|
| `docker-compose.yml` | Versión web en local: base de datos, tres servicios, Adminer y bandeja de correos. También las pruebas |
| `docker-compose.nube.yml` | Agrega suscripciones y el modo Cloud |
| `docker-compose.vps.yml` | Producción en el VPS: HTTPS, límites de memoria y puertos cerrados |
| `docker-compose.observabilidad.yml` | Prometheus, Grafana y alertas |

**Variables principales** (`.env.example` y `backend/.env.example` las describen, sin valores reales):

| Variable | Servicio | Uso |
|---|---|---|
| `AYNI_MODO` | Académico | `web` o `cloud` |
| `AYNI_URL_IA`, `AYNI_URL_ARCHIVOS`, `AYNI_URL_SUSCRIPCIONES` | Académico | Dirección de cada servicio |
| `AYNI_CLAVE_INTERNA` | Todos | Clave compartida entre servicios (secreto) |
| `DB_HOST`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Académico | Conexión a PostgreSQL (la contraseña es un secreto) |
| `DATABASE_URL` | Suscripciones | Conexión a PostgreSQL (secreto) |
| `S3_BUCKET` o `AYNI_CARPETA_ARCHIVOS` | Archivos | Dónde se guardan los objetos |

Para levantar todo en una computadora con Docker:

```bash
cp .env.example .env      # el panel "1. INICIO/AYNI.bat" crea este archivo con claves propias
docker compose up -d --build --wait
```

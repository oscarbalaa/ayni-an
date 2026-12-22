## Imágenes y Dockerfiles

Cada servicio tiene su Dockerfile. El del académico usa varias etapas: una compila la aplicación React, otra instala las dependencias de PHP y la última copia solo el resultado, de modo que ni Node.js ni las herramientas de compilación llegan a la imagen final. La @t:imagenes describe las cuatro imágenes con el tamaño medido en el equipo de construcción.

Tabla (imagenes): Imágenes de contenedor de AYNI
Anchos: 1.35,2.7,2,0.8,1.6,0.9
| Imagen | Dockerfile | Base | Puerto | Usuario | Tamaño |
|---|---|---|---|---|---|
| `academico` | `docker/app/Dockerfile` | `php:8.1-apache-bookworm` | 80 | `www-data` en Apache | 891 MB |
| `ia` | `servicios/ia/Dockerfile` | `python:3.13-slim` | 8080 | `10001`, sin privilegios | 202 MB |
| `archivos` | `servicios/archivos/Dockerfile` | `python:3.13-slim` | 8080 | `10001`, sin privilegios | 269 MB |
| `suscripciones` | `servicios/suscripciones/Dockerfile` | `python:3.13-slim` | 8080 | `10001`, sin privilegios | 223 MB |
Nota: Elaboración propia, con los tamaños que informa `docker image ls`. En local, la imagen `academico` se llama `ayni-app`.

El Dockerfile del servicio de inteligencia artificial muestra las prácticas comunes a los tres servicios de Python: imagen base reducida, dependencias fijadas, usuario sin privilegios y comprobación de salud.

```
# servicios/ia/Dockerfile
FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 PORT=8080
WORKDIR /srv
COPY ia/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt \
    && useradd --uid 10001 ayni
COPY comun ./comun
COPY ia/app ./app
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=20s --timeout=20s CMD python -c "…/salud…"
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port $PORT"]
```

La imagen de archivos incluye el adaptador web de AWS Lambda. Gracias a él, la misma imagen atiende peticiones HTTP en el VPS y se ejecuta como función en AWS, sin una línea de código específica de Lambda.

## Composición y dependencias

Docker Compose describe cómo se combinan los servicios en cada entorno. El archivo base se complementa con otros según el caso, como resume la @t:compose. Los servicios se inician en orden: el académico espera a que la base de datos, la IA y los archivos informen que están sanos.

Tabla (compose): Archivos de Docker Compose
Anchos: 2.6,5
| Archivo | Uso |
|---|---|
| `docker-compose.yml` | Versión web en local: base de datos, tres servicios, Adminer y bandeja de correos. Incluye los perfiles de pruebas |
| `docker-compose.nube.yml` | Agrega el servicio de suscripciones y activa el modo Cloud |
| `docker-compose.vps.yml` | Producción en el VPS: HTTPS, límites de memoria y puertos internos cerrados |
| `docker-compose.observabilidad.yml` | Prometheus, Grafana y Alertmanager |

## Variables de entorno

Ninguna imagen contiene direcciones ni contraseñas: todo se recibe por variables de entorno. Los archivos `.env.example` las describen sin valores reales. La @t:variables presenta las principales.

Tabla (variables): Variables de entorno principales
Anchos: 3,1.4,3,1
| Variable | Servicio | Uso | Secreta |
|---|---|---|---|
| `AYNI_MODO` | Académico | Elegir la versión: `web` o `cloud` | No |
| `AYNI_URL_IA`, `AYNI_URL_ARCHIVOS`, `AYNI_URL_SUSCRIPCIONES` | Académico | Dirección de cada servicio | No |
| `AYNI_CLAVE_INTERNA` | Todos | Clave compartida entre servicios | Sí |
| `DB_HOST`, `DB_DATABASE`, `DB_USERNAME` | Académico | Conexión a PostgreSQL | No |
| `DB_PASSWORD` | Académico | Contraseña de la base de datos | Sí |
| `DATABASE_URL` | Suscripciones | Conexión a PostgreSQL con contraseña | Sí |
| `S3_BUCKET` o `AYNI_CARPETA_ARCHIVOS` | Archivos | Dónde se guardan los objetos | No |

## Ejecución en cualquier computadora

Para comprobar que la instalación no depende de una computadora en particular, el 22 de diciembre de 2026 se clonó el repositorio público en una carpeta vacía, se construyeron las imágenes y se inició el sistema en otro puerto. La ruta de estado respondió correctamente. El único requisito es Docker:

```
git clone https://github.com/oscarbalaa/ayni-an.git
cd "ayni-an/SISTEMA WEB/ayni"
cp .env.example .env        # y se completan las claves
docker compose up -d --build --wait
```

En Windows y Linux, el panel `1. INICIO` ejecuta estos pasos con un menú y genera claves propias para cada instalación.

## Registro de imágenes

El guion de despliegue construye las cuatro imágenes con Cloud Build y las publica en Artifact Registry con dos etiquetas: el identificador del commit, que permite saber de qué código exacto salió cada imagen, y el número de versión. La de archivos se publica también en Amazon Elastic Container Registry (ECR), porque Lambda solo lee imágenes de ese registro. Una vez publicadas, se listan así:

```
gcloud artifacts docker images list \
  us-central1-docker.pkg.dev/<proyecto>/ayni --include-tags
```

**Estado al cierre de este informe.** Las imágenes están construidas y probadas en local, y sus identificadores constan en `docs/informe/evidencias/imagenes.txt`:

```
REPOSITORY:TAG               IMAGE ID       SIZE
ayni-app:local               883f85b14fbd   891MB
ayni-archivos:local          7391021ca953   269MB
ayni-ia:local                6cc8f2cde266   202MB
ayni-suscripciones:local     7bee1cb0f078   223MB
```

La publicación en Artifact Registry y en ECR está **pendiente**: requiere las cuentas con facturación activa y forma parte del mismo guion de despliegue.

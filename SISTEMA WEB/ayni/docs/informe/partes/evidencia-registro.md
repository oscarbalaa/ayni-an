**Estado.** Las cuatro imágenes están construidas y probadas en local; son las mismas que se publican:

| Imagen | Tamaño | Contenido |
|---|---|---|
| `ayni-app` (académico) | 891 MB | Apache, PHP 8.1, Laravel y la aplicación React compilada |
| `ayni-ia` | 202 MB | Python 3.13, FastAPI y el modelo exportado |
| `ayni-archivos` | 269 MB | Python 3.13, FastAPI y el cliente de S3 |
| `ayni-suscripciones` | 223 MB | Python 3.13 y FastAPI |

El listado con sus identificadores está en `docs/informe/evidencias/imagenes.txt`. **Pendiente:** publicarlas en Artifact Registry y ECR, que se hace dentro del mismo guion de despliegue cuando el grupo active las cuentas.

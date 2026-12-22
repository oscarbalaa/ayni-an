# Resumen de evolución

AYNI es un sistema de gestión académica que avisa a tiempo qué estudiantes están en riesgo y por qué. En la Unidad I era una aplicación Laravel completa. En la Unidad II la misma aplicación se amplió con microservicios, contenedores e inteligencia artificial.

{{evolucion}}

# Arquitectura distribuida

{{arquitectura}}

# Diseño de microservicios

{{microservicios}}

# Contrato de API

{{api}}

# Contenedorización

{{contenedores}}

# Registro de imágenes

Cada publicación construye las cuatro imágenes con Cloud Build y las guarda en **Artifact Registry** con dos etiquetas: el commit, que identifica el código exacto, y la versión. La imagen de archivos se guarda también en **Amazon ECR**, porque Lambda solo lee de ahí.

```bash
gcloud artifacts docker images list us-central1-docker.pkg.dev/<proyecto>/ayni --include-tags
```

{{evidencia-registro}}

# Integración de IA

{{ia}}

# Flujo completo

{{secuencia}}

# Pruebas de integración

{{pruebas}}

# Despliegue PaaS y serverless

| Componente | Plataforma | Función |
|---|---|---|
| Académico, IA y suscripciones | Google Cloud Run | Ejecutar los contenedores y escalar según el uso |
| Archivos | AWS Lambda con S3 | Guardar y entregar los archivos de los colegios |

El procedimiento está en `despliegue/aws/desplegar.sh` y `despliegue/gcp/desplegar.sh`.

{{evidencia-despliegue}}

# Prueba de Kubernetes y GKE

{{kubernetes}}

{{evidencia-kubernetes}}

# Seguridad y configuración

{{seguridad}}

# Investigación en desarrollo

{{antecedentes}}

{{investigacion}}

# Plan actualizado

| Tarea para la semana 16 | Responsable | Riesgo | Medida |
|---|---|---|---|
| Publicar en Google Cloud y AWS, y comprar y preparar el VPS | Oscar Balarezo | Cuentas sin facturación activa | Activarlas con anticipación; la práctica local queda como respaldo |
| Plan de migración y Kubernetes | Oscar Balarezo | Costo del clúster | Crearlo solo durante la práctica |
| Planes, precios, nicho e interfaces | Sofía Flores | Cambios de último minuto | Congelar la versión un día antes |
| Artículo y validación del colegio | Jerson Ramirez | Demora en la firma | Pedirla con el resumen de una página |
| Documentación de API, pruebas y manual de usuario | Sebastián Camargo | Capturas desactualizadas | Se generan con las pruebas automáticas |
| Informe, diagramas y carpetas de entrega | José Nuñez | Versiones distintas del informe | Una sola fuente en el repositorio |

# Declaración de autenticidad

{{declaracion}}

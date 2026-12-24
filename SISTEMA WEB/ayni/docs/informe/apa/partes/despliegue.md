## Plataformas y función de cada una

La @t:plataformas indica qué ejecuta cada plataforma. La versión Cloud se reparte entre Google Cloud y AWS. La versión web se instala completa en un VPS.

Tabla (plataformas): Papel de cada plataforma de despliegue
Anchos: 1.3,2.6,2.2,1.8
| Aspecto | Google Cloud | AWS | VPS Hostinger |
|---|---|---|---|
| Papel | Nube principal de la versión Cloud | Segunda nube de la versión Cloud | Versión web completa |
| Qué ejecuta | Académico, IA, archivos, suscripciones y PostgreSQL | Almacenamiento de los archivos | Académico, IA, archivos y PostgreSQL |
| Servicios utilizados | Cloud Run, Cloud SQL, Artifact Registry, Cloud Build, Secret Manager, Cloud Scheduler y Cloud Monitoring | S3, IAM, STS y CloudFormation | Coolify, Docker Compose y Caddy |
| Modelo | PaaS y cómputo sin servidor | Almacenamiento administrado | IaaS |
| Comunicación | Llama a S3 por HTTPS con credenciales temporales | Solo acepta la identidad del servicio de archivos | No depende de las dos nubes |

## Multicloud, dos plataformas y servicios auxiliares

- **Multicloud real:** Google Cloud ejecuta el sistema y AWS guarda los archivos del mismo producto. Si S3 no responde, no se pueden subir ni descargar archivos; las notas, la asistencia y las alertas siguen.
- **Despliegue en dos plataformas:** la versión Cloud y la versión web son instalaciones independientes del mismo código, que pueden compararse.
- **Servicios auxiliares:** GitHub, para el código; Cloudflare, para el dominio, y Gmail, para los correos. No ejecutan componentes de AYNI.

## Procedimiento de publicación

El guion de Google Cloud habilita las API, construye las imágenes, guarda los secretos, crea la base de datos y las cuentas de servicio, aplica las migraciones de cada colegio y, por último, publica la versión nueva. Puede repetirse: crea lo que falta y actualiza lo demás.

```
bash despliegue/gcp/desplegar.sh       # Cloud Run, Cloud SQL y lo demás
# En CloudFormation: despliegue/aws/rol-google.yaml (bucket y uniqueId de ayni-archivos)
# En .env.gcp: S3_BUCKET y AWS_ROL_GOOGLE, y se repite desplegar.sh
```

La versión web se publica desde Coolify, con `docker-compose.coolify.yml`. En un servidor propio sin panel se usa `bash despliegue/vps/instalar.sh dominio.pe`.

## Estado de la publicación

La @t:estado-despliegue informa el estado al 24 de diciembre de 2026.

Tabla (estado-despliegue): Estado del despliegue en cada entorno
Anchos: 2.4,1.8,3.4
| Entorno | Estado | Dirección y pendientes |
|---|---|---|
| Versiones web y Cloud en contenedores, local | Ejecutadas y probadas | Nada pendiente |
| Google Cloud, sistema de la versión Cloud | Publicado el 23 de diciembre | https://ayni-642956566479.us-central1.run.app. Pendiente: correo y destinatario de las alertas |
| AWS, archivos de la versión Cloud | En uso desde el 24 de diciembre | Bucket privado `ayni-cloud-archivos-7k2p`. Pendiente: activar versiones y crear una alerta de gasto |
| VPS de Hostinger, versión web | Publicada el 23 de diciembre | https://ayni.ruta-practica.com. Pendiente: correo y respaldo diario |
Nota: Elaboración propia.

La carpeta `despliegue/aws` conserva además dos alternativas que no están en uso: `plantilla.yaml` y `desplegar.sh`, para ejecutar el servicio de archivos en Lambda, y `servidor.yaml` con `compose.yml`, para una copia completa en EC2.

La ruta de estado de la versión Cloud respondió así en Google Cloud:

```
$ curl https://ayni-642956566479.us-central1.run.app/api/v1/health
{ "estado":"ok", "aplicacion":"AYNI", "version":"1.0.0", "modo":"cloud",
  "hora_servidor":"2026-12-24T00:42:50-05:00",
  "zona_horaria":"America/Lima", "base_de_datos":{"conectada":true} }
```

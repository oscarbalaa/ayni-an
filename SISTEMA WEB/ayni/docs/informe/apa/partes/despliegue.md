## Plataformas y función de cada una

La @t:plataformas indica qué ejecuta cada plataforma. En la versión Cloud, el servicio académico, el de IA y el de suscripciones se ejecutan en Google Cloud Run; el de archivos, en AWS Lambda. La versión web se instala completa en un VPS.

Tabla (plataformas): Papel de cada plataforma de despliegue
Anchos: 1.3,2.6,2.2,1.8
| Aspecto | Google Cloud | AWS | VPS Hostinger |
|---|---|---|---|
| Papel | Nube principal | Segunda nube | Versión web completa |
| Qué ejecuta | Académico, IA, suscripciones y PostgreSQL | Archivos | Académico, IA, archivos y PostgreSQL |
| Servicios utilizados | Cloud Run, Cloud SQL, Artifact Registry, Cloud Build, Secret Manager, Cloud Scheduler y Cloud Monitoring | Lambda, S3, ECR, CloudFormation y CloudWatch | Docker Compose y Caddy |
| Modelo | PaaS y cómputo sin servidor | Cómputo sin servidor | IaaS |
| Comunicación | Con AWS, por HTTPS y clave interna | Solo recibe peticiones del académico | No depende de las otras dos |

## Multicloud, dos plataformas y servicios auxiliares

La guía pide distinguir tres conceptos. En AYNI se presentan así:

- **Multicloud real:** Google Cloud y AWS ejecutan partes distintas del mismo producto y se necesitan entre sí. Todo archivo que se sube en la versión Cloud pasa por Lambda y queda en S3; si AWS dejara de responder, no se podrían adjuntar archivos.
- **Despliegue en dos plataformas:** la versión Cloud y la versión web son instalaciones independientes del mismo código, que pueden compararse.
- **Servicios auxiliares:** GitHub, para el código, y Gmail, para los correos. No ejecutan componentes de AYNI y no se cuentan como nube.

## Procedimiento de publicación

La publicación está automatizada en tres guiones que pueden repetirse: crean lo que falta y actualizan lo demás. El de Google Cloud habilita las API, construye las imágenes, guarda los secretos, crea la base de datos y las cuentas de servicio, aplica las migraciones de cada colegio y, por último, publica la versión nueva:

```
bash despliegue/aws/desplegar.sh       # Lambda, S3 y ECR
bash despliegue/gcp/desplegar.sh       # Cloud Run, Cloud SQL y lo demás
bash despliegue/vps/instalar.sh dominio.pe   # versión web en el VPS
```

El orden importa. AWS se publica primero porque Google Cloud necesita conocer la dirección del servicio de archivos, y las migraciones se aplican antes de dirigir el tráfico a la versión nueva.

## Estado de la publicación

La @t:estado-despliegue informa el estado real en la fecha de este documento. Lo pendiente se declara como tal y no se presenta como realizado.

Tabla (estado-despliegue): Estado del despliegue en cada entorno
Anchos: 2.4,1.8,3.4
| Entorno | Estado | Qué falta |
|---|---|---|
| Versión web en contenedores, local | Ejecutada y probada | Nada |
| Versión Cloud en contenedores, local | Ejecutada y probada | Nada |
| Google Cloud Run, Cloud SQL y Artifact Registry | **Pendiente** | Cuenta con facturación activa; luego, ejecutar `despliegue/gcp/desplegar.sh` |
| AWS Lambda, S3 y ECR | **Pendiente** | Cuenta de AWS; luego, ejecutar `despliegue/aws/desplegar.sh` |
| VPS de Hostinger | **Pendiente** | Adquirir el KVM 1 y apuntar el dominio; luego, ejecutar `despliegue/vps/instalar.sh` |
Nota: Elaboración propia. Los guiones de publicación aún no se ejecutaron en las nubes reales. Al publicar se agregan la dirección, la fecha y las capturas.

Las dos versiones se ejecutan en local con las mismas imágenes que se publicarán. La ruta de estado de la versión Cloud respondió así durante las pruebas:

```
$ curl http://localhost:8088/api/v1/health
{ "estado":"ok", "aplicacion":"AYNI", "version":"1.0.0", "modo":"cloud",
  "hora_servidor":"2026-12-22T09:30:36-05:00",
  "zona_horaria":"America/Lima", "base_de_datos":{"conectada":true} }
```

Precios de lista consultados el 22 de diciembre de 2026 en las páginas oficiales de cada proveedor. Son **estimaciones**, no facturas: el costo real se confirma con el uso.

| Recurso | Precio de lista | Supuesto | Al mes (USD) |
|---|---|---|---|
| **Versión web** | | | |
| VPS Hostinger KVM 1 (1 vCPU, 4 GB, 50 GB) | 6,49 al mes, pagando 24 meses (155,76); renueva a 11,99 | Un servidor | **6,49** |
| **Versión Cloud** | | | |
| Cloud SQL `db-f1-micro` | 0,0105 por hora | Encendida todo el mes (730 h) | 7,67 |
| Disco SSD de Cloud SQL | 0,000232877 por GiB y hora | 10 GiB | 1,70 |
| Cloud Run (3 servicios) | Gratis hasta el límite mensual | Sin instancias mínimas y con el tráfico de una demostración | 0,00 |
| Amazon S3 | 0,023 por GB | 5 GB | 0,12 |
| AWS Lambda | Por petición y duración, con nivel gratuito | Uso de demostración | 0,00 |
| Artifact Registry, Secret Manager, Scheduler, copias y tráfico | Por uso | Margen estimado por el grupo | 2,00 |
| **Total Cloud con uso de demostración** | | | **≈ 11,50** |
| Práctica de GKE | 0,10 por hora de clúster, con 74,40 de crédito mensual; los pods se cobran aparte | Unas horas y se borra | < 1,00 |

Google Cloud ofrece 300 USD de crédito a cuentas nuevas y AWS 100 USD al crearla y hasta 100 más, de modo que la demostración no debería generar cobros.

**Qué hace crecer el costo:** la base de datos, porque está siempre encendida; las instancias mínimas de Cloud Run; y el tráfico de archivos hacia afuera.

**Decisiones de optimización:**

- Cloud Run baja a cero. Antes de la exposición se fija una instancia mínima (`MINIMO=1`) para evitar el arranque en frío, y después se quita.
- La base es la más pequeña. Google no cubre este tamaño con su acuerdo de servicio, así que un colegio que pague debe pasar a `db-custom-1-3840`.
- Los esquemas comparten la misma instancia: sumar un colegio casi no aumenta el costo fijo.
- El modelo de IA se evalúa sin scikit-learn, con una imagen y una memoria pequeñas.
- El clúster de Kubernetes existe solo durante la práctica.

**Límites configurados:** 3 instancias por servicio, 4 MB por archivo en la versión Cloud (Lambda recibe hasta 6 MB por petición y el archivo viaja codificado) y los topes de estudiantes, espacio y predicciones de cada plan.

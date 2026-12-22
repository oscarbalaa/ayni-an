## Estimación de costos

La @t:costos reúne los precios de lista consultados el 22 de diciembre de 2026 en las páginas oficiales de cada proveedor. Son **estimaciones** y no facturas: el costo real se confirmará con el uso.

Tabla (costos): Estimación del costo mensual por versión
Anchos: 2.3,2.6,2.2,1
| Recurso | Precio de lista (US$) | Supuesto | Al mes (US$) |
|---|---|---|---|
| **Versión web** | | | |
| VPS Hostinger KVM 1 (1 vCPU, 4 GB, 50 GB) | 6,49 al mes con pago por 24 meses (155,76); renueva a 11,99 | Un servidor | 6,49 |
| **Versión Cloud** | | | |
| Cloud SQL `db-f1-micro` | 0,0105 por hora | Encendida todo el mes (730 h) | 7,67 |
| Disco SSD de Cloud SQL | 0,000232877 por GiB y hora | 10 GiB | 1,70 |
| Cloud Run, 3 servicios | Gratis hasta el límite mensual | Sin instancias mínimas; tráfico de demostración | 0,00 |
| Amazon S3 | 0,023 por GB | 5 GB | 0,12 |
| AWS Lambda | Por petición y duración, con nivel gratuito | Uso de demostración | 0,00 |
| Artifact Registry, Secret Manager, Scheduler, copias y tráfico | Por uso | Margen estimado por el grupo | 2,00 |
| **Total de la versión Cloud** | | | **≈ 11,50** |
| Práctica de GKE | 0,10 por hora de clúster, con 74,40 de crédito mensual | Unas horas, y se borra | < 1,00 |
Nota: Elaboración propia. Google Cloud ofrece 300 dólares de crédito a las cuentas nuevas, y AWS 100 al crearla y hasta 100 más, por lo que la demostración no debería generar cobros.

## Qué hace crecer el costo

El componente que más pesa es la base de datos, porque permanece encendida aunque nadie la use. Le siguen las instancias mínimas de Cloud Run, si se activan para evitar el arranque en frío, y el tráfico de archivos hacia Internet. En cambio, sumar un colegio casi no aumenta el costo fijo, porque los esquemas comparten la misma instancia. Esa es la razón económica del modelo de suscripción.

## Decisiones de optimización y límites

- **Cómputo que baja a cero.** Cloud Run no cobra sin tráfico. Antes de una demostración se fija una instancia mínima, y después se quita.
- **Base de datos mínima para la demostración.** El tamaño elegido no está cubierto por el acuerdo de servicio de Google; un colegio que pague debe pasar a `db-custom-1-3840`.
- **Modelo liviano.** La IA se evalúa sin scikit-learn, con una imagen y una memoria pequeñas.
- **Clúster temporal.** Kubernetes existe solo durante la práctica.
- **Límites configurados.** Tres instancias por servicio como máximo, 4 MB por archivo en la versión Cloud y los topes de estudiantes, espacio y predicciones de cada plan.

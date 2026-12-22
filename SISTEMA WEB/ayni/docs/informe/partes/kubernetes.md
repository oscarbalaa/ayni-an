Los manifiestos están en `despliegue/k8s` y usan las mismas imágenes:

| Objeto | Cantidad | Detalle |
|---|---|---|
| Namespace | 1 | `ayni` |
| Deployment | 4 | `academico` (2 réplicas), `ia` (2), `archivos` (1), `suscripciones` (1) |
| StatefulSet | 1 | `bd`, solo para la práctica; en producción es Cloud SQL |
| Service | 5 | `academico` es LoadBalancer; los demás son internos |
| HorizontalPodAutoscaler | 1 | `ia`: de 2 a 4 réplicas según CPU |
| PersistentVolumeClaim | 2 | Datos de PostgreSQL y archivos |
| ConfigMap y Secret | 1 y 1 | El secreto se crea por línea de comandos: no está en el repositorio |

La cantidad de servicios responde a la arquitectura: uno por microservicio y uno para la base. Cada Deployment tiene sondas de disponibilidad y de vida, solicitudes y límites de memoria. Los contenedores de Python corren sin privilegios y con el sistema de archivos de solo lectura.

**Por qué producción usa Cloud Run y no GKE.** Con pocos colegios la carga es baja y tiene picos (la entrada a clases y el cierre de bimestre). Cloud Run cobra por uso y puede bajar a cero; un clúster cobra por los pods encendidos todo el día y pide operarlo. Kubernetes convendría con carga constante o si un colegio exigiera su propio clúster.

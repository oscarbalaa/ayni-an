## Práctica de Kubernetes

Los manifiestos están en `despliegue/k8s` y usan las mismas imágenes que los demás entornos. La @t:k8s-objetos enumera los objetos definidos.

Tabla (k8s-objetos): Objetos de Kubernetes definidos
Anchos: 2.2,0.8,5
| Objeto | Cantidad | Detalle |
|---|---|---|
| Namespace | 1 | `ayni` |
| Deployment | 4 | `academico` (2 réplicas), `ia` (2), `archivos` (1) y `suscripciones` (1) |
| StatefulSet | 1 | `bd`, solo para la práctica; en producción la base es Cloud SQL |
| Service | 5 | `academico` es de tipo LoadBalancer; los demás son internos |
| HorizontalPodAutoscaler | 1 | `ia`: de 2 a 4 réplicas según el uso de procesador |
| PersistentVolumeClaim | 2 | Datos de PostgreSQL y archivos |
| ConfigMap y Secret | 1 y 1 | El secreto se crea por línea de comandos y no está en el repositorio |

El siguiente fragmento corresponde al Deployment de inteligencia artificial. Declara sus réplicas, sus sondas, sus recursos y un contexto de seguridad sin privilegios:

```
# despliegue/k8s/servicios.yaml (fragmento)
kind: Deployment
metadata: { name: ia }
spec:
  replicas: 2
  template:
    spec:
      securityContext: { runAsNonRoot: true, runAsUser: 10001 }
      containers:
        - name: ia
          readinessProbe: { httpGet: { path: /salud, port: 8080 } }
          startupProbe:   { httpGet: { path: /metricas, port: 8080 },
                            periodSeconds: 5, failureThreshold: 24 }
          resources: { requests: { cpu: 100m, memory: 128Mi },
                       limits: { memory: 256Mi } }
          securityContext: { readOnlyRootFilesystem: true,
                             allowPrivilegeEscalation: false }
```

La práctica se realizó el 22 de diciembre de 2026. Como todavía no se dispone de una cuenta de Google Cloud con facturación, los manifiestos se aplicaron en un clúster local de k3s v1.34.1. **No es Google Kubernetes Engine (GKE)**; los mismos archivos se aplican allí cambiando la dirección de las imágenes. La @t:k8s-pruebas resume lo comprobado.

Tabla (k8s-pruebas): Comprobaciones realizadas en el clúster
Anchos: 3,4.4
| Prueba | Resultado |
|---|---|
| Crear los objetos | 7 pods en ejecución, 4 Deployment, 1 StatefulSet y 5 Service |
| Entrar por el Service de tipo LoadBalancer | `GET /api/v1/health` responde 200 y la base está conectada |
| Escalar `archivos` a 2 réplicas | 2 de 2 disponibles |
| Borrar un pod de `ia` | El Deployment lo reemplaza y vuelve a 2 de 2 |
| Publicar una versión nueva de `ia` y volver atrás | `rollout undo` la revierte y las 2 réplicas quedan disponibles |

La salida de `kubectl` después de esas pruebas fue la siguiente; el registro completo está en `docs/informe/evidencias/kubernetes.txt`:

```
$ kubectl get deployments,services
NAME                            READY   UP-TO-DATE   AVAILABLE
deployment.apps/academico       2/2     2            2
deployment.apps/archivos        2/2     2            2
deployment.apps/ia              2/2     2            2
deployment.apps/suscripciones   1/1     1            1

NAME                    TYPE           EXTERNAL-IP   PORT(S)
service/academico       LoadBalancer   172.17.0.2    80:31190/TCP
service/archivos        ClusterIP      <none>        8080/TCP
service/bd              ClusterIP      <none>        5432/TCP
service/ia              ClusterIP      <none>        8080/TCP
service/suscripciones   ClusterIP      <none>        8080/TCP
```

La práctica dejó una corrección. En el primer arranque, Kubernetes reinició los pods de IA porque la sonda de vida empezaba demasiado pronto para un nodo lento. Se agregó una sonda de arranque de hasta dos minutos y en la segunda publicación no hubo reinicios. En cambio, el escalado automático se creó pero no se midió: el clúster local no incluye el servidor de métricas y por eso muestra `cpu: <unknown>`.

## Por qué la producción usa Cloud Run

Kubernetes ofrece más control, pero también exige operarlo. Con pocos colegios la carga es baja y tiene picos cortos. Cloud Run cobra por uso y puede bajar a cero, mientras que un clúster cobra por los pods encendidos todo el día. Kubernetes convendría con una carga constante, o si un colegio exigiera su propio clúster. Como las imágenes son las mismas, el cambio no obligaría a modificar la aplicación.

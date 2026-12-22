**Práctica realizada el 22 de diciembre de 2026.** Como todavía no hay una cuenta de Google Cloud con facturación, los manifiestos se aplicaron en un clúster local de **k3s v1.34.1**, con `bash despliegue/k8s/local.sh crear`. **No es GKE:** los mismos archivos se aplican allí cambiando la dirección de las imágenes.

| Prueba | Resultado |
|---|---|
| Crear los objetos | 7 pods en ejecución, 4 Deployment, 1 StatefulSet y 5 Service |
| Entrar por el Service LoadBalancer | `GET /api/v1/health` responde 200 y la base está conectada |
| Escalar `archivos` a 2 réplicas | 2 de 2 disponibles |
| Borrar un pod de `ia` | El Deployment lo reemplaza y vuelve a 2 de 2 |
| Publicar una versión nueva de `ia` y volver atrás | `rollout undo` la revierte y las 2 réplicas quedan disponibles |

**Lo que se corrigió.** En el primer arranque, el nodo era lento y Kubernetes reinició los pods de IA porque la sonda de vida empezaba demasiado pronto. Se agregó una sonda de arranque de hasta 2 minutos; en la segunda publicación hubo 0 reinicios.

**Lo que no se probó.** El escalado automático (HPA) se creó, pero no se midió: el clúster local no incluye el servidor de métricas y por eso muestra `cpu: <unknown>`. En GKE viene activo.

La salida completa está en `docs/informe/evidencias/kubernetes.txt`.

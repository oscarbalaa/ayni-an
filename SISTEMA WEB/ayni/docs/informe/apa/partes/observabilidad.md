## Registros

Todos los servicios escriben una línea JSON por petición con el servicio, la ruta sin sus valores, el estado, la duración y la traza. No se registran nombres, documentos ni contenido. La traza se genera en la primera petición y viaja en la cabecera `X-Request-ID`, de modo que al buscarla aparece el recorrido completo de una operación. Las dos líneas siguientes pertenecen al mismo recálculo de riesgo:

```
{"servicio":"academico","traza":"d414a018-ee92-40c3-b5b0-b990c865fd84",
 "ruta":"api/v1/admin/riesgo/recalcular","estado":200,"ms":8332.7}
{"servicio":"ia","traza":"d414a018-ee92-40c3-b5b0-b990c865fd84",
 "ruta":"/v1/predicciones","estado":200,"ms":234.6}
```

El ejemplo es útil por sí mismo: muestra que la inteligencia artificial responde en 0,2 segundos y que el resto del tiempo se emplea en reunir los indicadores de los 535 estudiantes y en guardar los resultados. Si hubiera que acelerar la operación, no convendría empezar por el modelo.

## Métricas

Las métricas de la plataforma y las de la inteligencia artificial se miden por separado (@t:metricas), porque un servicio puede responder rápido y equivocarse.

Tabla (metricas): Métricas de la plataforma y de la inteligencia artificial
Anchos: 1,1
| Plataforma | Inteligencia artificial |
|---|---|
| Disponibilidad medida desde fuera | Predicciones realizadas |
| Peticiones por segundo y errores 5xx por servicio | Distribución por nivel de riesgo |
| Latencia p95 | Porcentaje de riesgo alto: un cambio brusco obliga a revisar los datos o el modelo |
| Instancias, procesador y conexiones de la base | Versión del modelo que respondió |

En Google Cloud se consultan en un panel de Cloud Monitoring, definido en `despliegue/observabilidad/panel-gcp.json`; en AWS, en CloudWatch, con los registros de Lambda conservados 30 días; en el VPS y en local, en Grafana con Prometheus.

## Alertas

La @t:alertas enumera las condiciones que generan un aviso por correo al equipo.

Tabla (alertas): Alertas configuradas
Anchos: 1.6,3.4,2.4
| Alerta | Condición | Dónde |
|---|---|---|
| AYNI no responde | La sonda externa falla | Cloud Monitoring y Prometheus |
| Muchos errores | Respuestas 5xx por encima del umbral durante 5 minutos | Cloud Monitoring y Prometheus |
| Lentitud | p95 mayor de 3 s en la versión Cloud, o de 1 s en la IA en el VPS | Cloud Monitoring y Prometheus |
| Servicio caído | Un servicio no responde durante 1 minuto | Prometheus |
| Archivos con errores | Más de 3 errores de Lambda en 5 minutos | CloudWatch |

Cada regla se declara en un archivo versionado. La de servicio caído, por ejemplo, es la siguiente:

```
# despliegue/observabilidad/reglas.yml
- alert: ServicioCaido
  expr: up{job="servicios"} == 0
  for: 1m
  labels: { gravedad: alta }
  annotations: { resumen: "El servicio {{ $labels.instance }} no responde" }
```

## Prueba con una falla real

El 22 de diciembre de 2026 se detuvo el servicio de inteligencia artificial en la versión Cloud ejecutada en local, y se midió qué ocurría (@t:falla). El registro y el panel coincidieron con lo esperado.

Tabla (falla): Cronología de la falla provocada
Anchos: 1,6
| Hora | Qué ocurrió |
|---|---|
| 09:09:38 | Se detiene el servicio de IA |
| 09:09:53 | Recalcular el riesgo responde 200. El registro dice «La IA no respondió: se usan las reglas» |
| 09:11:19 | Llega el correo de la alerta `ServicioCaido`, 1 minuto y 41 segundos después de la caída |
| 09:16:19 | Con el servicio encendido de nuevo, llega el correo de alerta resuelta |

La @f:grafana muestra el panel durante la prueba y la @f:correo-alerta, el correo recibido.

![Panel de Grafana durante la caída y la recuperación del servicio de IA](evidencias/grafana.png){grafana}
Nota: Captura del entorno local, 22 de diciembre de 2026.

![Correo de alerta recibido durante la prueba](evidencias/alerta-correo.png){correo-alerta ancho=13}
Nota: Captura de la bandeja de correos de prueba del entorno local.

Las capturas de Cloud Monitoring y CloudWatch están **pendientes**: se toman después de publicar.

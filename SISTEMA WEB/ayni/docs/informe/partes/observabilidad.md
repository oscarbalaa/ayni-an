**Registros.** Todos los servicios escriben una línea JSON por petición con el servicio, la ruta sin sus valores, el estado, la duración y la traza:

```json
{"severity":"INFO","message":"peticion","servicio":"ia","traza":"6f1c…","metodo":"POST","ruta":"/v1/predicciones","estado":200,"ms":41.7}
```

Buscar una traza muestra el recorrido completo de una operación por los servicios. No se registran nombres, documentos ni contenido.

**Métricas de la plataforma y métricas de la IA, por separado:**

| Plataforma | IA |
|---|---|
| Disponibilidad, medida desde fuera | Predicciones realizadas |
| Peticiones por segundo y errores 5xx por servicio | Distribución por nivel de riesgo |
| Latencia p95 | Porcentaje de riesgo alto: si cambia de golpe, hay que revisar los datos o el modelo |
| Instancias, CPU y conexiones de la base | Versión del modelo que respondió |

**Dónde se ven:**

- **Google Cloud:** panel **AYNI Cloud** en Cloud Monitoring (`despliegue/observabilidad/panel-gcp.json`) y Cloud Logging.
- **AWS:** CloudWatch, con los registros de Lambda guardados 30 días.
- **VPS y local:** Grafana con Prometheus (`docker-compose.observabilidad.yml`).

**Alertas:**

| Alerta | Condición | Dónde |
|---|---|---|
| AYNI no responde | La sonda externa falla | Cloud Monitoring y Prometheus |
| Errores | 5xx por encima del umbral durante 5 minutos | Cloud Monitoring y Prometheus |
| Lentitud | p95 mayor de 3 s (Cloud) o de 1 s en la IA (VPS) | Cloud Monitoring y Prometheus |
| Servicio caído | Un servicio no responde durante 1 minuto | Prometheus |
| Archivos con errores | Más de 3 errores de Lambda en 5 minutos | CloudWatch |

Las alertas llegan por correo al equipo.

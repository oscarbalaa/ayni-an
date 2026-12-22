**Prueba con una falla real, el 22 de diciembre de 2026,** en la versión Cloud ejecutada en local. Se detuvo el servicio de IA y se midió qué ocurría:

| Hora | Qué pasó |
|---|---|
| 09:09:38 | Se detiene el servicio de IA |
| 09:09:53 | Recalcular el riesgo responde 200. El registro dice «La IA no respondió: se usan las reglas» |
| 09:11:19 | Llega el correo de la alerta `ServicioCaido` (1 min 41 s después) |
| 09:16:19 | Con el servicio encendido otra vez, llega el correo de alerta resuelta |

![Panel de Grafana durante la prueba: la caída y la recuperación de la IA](evidencias/grafana.png)

![Correo de la alerta](evidencias/alerta-correo.png)

**Una operación en dos servicios.** Recalcular el riesgo dejó la misma traza en los registros del académico y de la IA:

```json
{"servicio":"academico","traza":"d414a018-ee92-40c3-b5b0-b990c865fd84","ruta":"api/v1/admin/riesgo/recalcular","estado":200,"ms":8332.7}
{"servicio":"ia","traza":"d414a018-ee92-40c3-b5b0-b990c865fd84","ruta":"/v1/predicciones","estado":200,"ms":234.6}
```

También muestra dónde se va el tiempo: la IA responde en 0,2 s y el resto es reunir los indicadores de 535 estudiantes y guardar los resultados.

**Pendiente:** las capturas de Cloud Monitoring y CloudWatch, que se toman después de publicar.

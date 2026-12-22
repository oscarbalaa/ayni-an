**Funcionalidad que se evalúa.** La predicción de riesgo académico con factores explicados.

**Pregunta.** ¿Un modelo de aprendizaje automático identifica mejor que un motor de reglas a los estudiantes que terminarán el bimestre con asistencia menor de 85 % o promedio menor de 11, con lo que se sabe en las semanas 3, 5 y 7?

**Preguntas secundarias.** ¿Aportan la conducta y las llamadas a Dirección? ¿El servicio responde con una latencia que permita usarlo en pantalla?

| Elemento | Definición |
|---|---|
| Datos | 15 576 evaluaciones de 535 estudiantes, 2024 a 2026. **Sintéticos** |
| Inclusión | Matrículas activas con al menos una clase registrada hasta la fecha de corte |
| Exclusión | Matrículas no activas y cortes sin clases o sin evaluaciones posteriores, porque no se conoce el resultado |
| Baseline | Motor de reglas v0, que es lo que el colegio tendría sin IA; y regresión logística, el modelo más simple |
| Separación | Por tiempo: 2024 entrena, 2025 elige modelo y umbrales, 2026 mide |
| Métrica principal | PR-AUC, adecuada cuando los casos son pocos (10,3 % en 2026) |
| Métricas secundarias | ROC-AUC, Brier, precisión, sensibilidad y F1 |
| Métricas de la nube, aparte | Latencia p50, p95 y p99, peticiones por segundo y errores |
| Incertidumbre | Intervalos de 95 % con remuestreo por estudiante |
| Reproducción | `servicios/ia/entrenamiento/entrenar.py` con semilla fija; la huella del conjunto de datos queda en `metricas.json` |

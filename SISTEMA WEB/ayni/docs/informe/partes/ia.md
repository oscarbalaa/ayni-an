**Objetivo funcional.** Avisar a tiempo, en las semanas 3, 5 y 7 de cada bimestre, qué estudiantes probablemente lo terminarán con asistencia menor de 85 % o promedio menor de 11, y explicar por qué. La IA orienta la revisión del tutor: no decide, no sanciona y no cambia notas.

**Modelo elegido.** Árboles potenciados por gradiente (*gradient boosting*) con restricciones monótonas: el modelo no puede aprender, por ejemplo, que faltar más baja el riesgo. Se entrena con scikit-learn y se exporta a un archivo JSON que el servicio evalúa sin esa biblioteca, de modo que la imagen es liviana y el resultado se puede auditar.

**Entrada.** Catorce valores numéricos por estudiante, ninguno identifica a la persona:

| Grupo | Señales |
|---|---|
| Asistencia | Porcentaje del bimestre, de las últimas semanas, tardanzas, asistencia del bimestre previo |
| Rendimiento | Promedio, promedio más bajo, tendencia, evaluaciones no entregadas, promedio previo |
| Conducta | Número de incidencias y su gravedad acumulada |
| Dirección | Llamadas a Dirección y citas al apoderado |
| Tiempo | Semana del bimestre |

**Salida.** Probabilidad, nivel (alto, medio o bajo) y la contribución de cada factor. La pantalla la muestra como barras: las que suben el riesgo y las que lo bajan.

**Persistencia y trazabilidad.** Cada evaluación queda en la base de datos con la versión del modelo, la probabilidad, los factores, la fecha y el bimestre. La alerta conserva quién la atendió y qué hizo. Así se puede saber por qué se avisó algo meses después.

**Tratamiento de errores.** Si el servicio no responde, si el plan agotó sus predicciones o si falta información, AYNI usa el motor de reglas de la Unidad I y lo indica en la alerta. Los valores que faltan se completan con la mediana del entrenamiento.

**Protección de datos.** El servicio no recibe nombres, DNI ni códigos y rechaza cualquier campo que no esté en el contrato. No guarda lo que recibe: en sus registros solo quedan totales por nivel.

**Limitaciones.** El modelo se entrenó con **datos sintéticos**: demuestra que el proceso funciona de principio a fin, pero no prueba que acierte con estudiantes reales. Antes de usarlo en un colegio hay que volver a medirlo con sus datos, con autorización y anonimizados.

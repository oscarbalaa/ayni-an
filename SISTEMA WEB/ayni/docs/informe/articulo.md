**Autores:** Oscar Isaac Balarezo Castañeda, Lucciano Sebastián Camargo Herrera, Sofía Sharon Flores García, José Gerardo Núñez Chávez y Jerson Ramírez Aranda

**Filiación:** Escuela Profesional de Ingeniería de Sistemas e Informática, Universidad Nacional del Santa, Nuevo Chimbote, Perú

# Resumen

Los colegios registran asistencia, notas y conducta, pero suelen juntarlas cuando el bimestre ya terminó. Este trabajo presenta AYNI, una plataforma web multicloud que estima el riesgo académico en las semanas 3, 5 y 7 de cada bimestre y explica cada resultado. Se comparó un modelo de árboles potenciados con restricciones monótonas contra un motor de reglas y una regresión logística, con 15 576 evaluaciones **sintéticas** de 535 estudiantes, separadas por año. En la prueba de 2026, el modelo obtuvo una PR-AUC de 0,658 (IC 95 %: 0,563 a 0,735), frente a 0,465 de las reglas. Las señales de conducta y las llamadas a Dirección no mostraron una mejora demostrable: el intervalo de su aporte incluye el cero. El modelo funciona como microservicio, recibe solo indicadores numéricos y tiene las reglas como respaldo. Los resultados validan el procedimiento y la arquitectura, no el acierto con estudiantes reales.

**Palabras clave:** alerta temprana, riesgo académico, aprendizaje automático explicable, microservicios, multicloud.

# Introducción

Un estudiante rara vez entra en riesgo de un día para otro. Antes falta más, baja en uno o dos cursos o acumula incidencias. Esos datos existen en el colegio, pero en registros distintos, y el tutor los ve juntos cuando ya se entregaron las notas.

Una regla fija, como "asistencia menor de 85 %", es fácil de entender, pero no combina señales débiles. Un modelo estadístico sí puede hacerlo, aunque un colegio no debería actuar sobre un número que nadie sabe explicar. Además, el servicio tiene que ser barato, no exponer datos de menores y seguir funcionando si la parte de IA falla.

La pregunta principal es: **¿un modelo de aprendizaje automático identifica mejor que un motor de reglas a los estudiantes que terminarán el bimestre con asistencia menor de 85 % o promedio menor de 11, con lo que se sabe en las semanas 3, 5 y 7?** También se estudia si aportan la conducta y las llamadas a Dirección, y si el servicio responde con una latencia adecuada.

Las contribuciones son tres:

1. Una comparación reproducible contra un baseline de reglas que ya estaba en uso en la aplicación.
2. Un servicio de predicción explicable, sin datos personales y con respaldo automático.
3. Una arquitectura que se despliega en un solo servidor o repartida entre dos nubes con el mismo código.

# Trabajos relacionados

{{antecedentes}}

La mayoría de los modelos recientes estudia el abandono en la universidad. AYNI se distingue en el nivel (primaria y secundaria), en el momento de la predicción (dentro del bimestre, cuando aún se puede actuar) y en que compara contra las reglas que el colegio usaría sin IA.

# Metodología

## Datos

El conjunto tiene 15 576 evaluaciones de 535 estudiantes entre 2024 y 2026. **Los datos son sintéticos**: reproducen la estructura de un colegio peruano de primaria y secundaria, sin información de personas reales. Cada fila resume lo que se sabía de un estudiante en la semana 3, 5 o 7 de un bimestre: asistencia acumulada y reciente, tardanzas, promedios, cursos desaprobados, tendencia, entregas pendientes, incidencias y llamadas a Dirección.

- **Inclusión:** matrículas activas con al menos una clase registrada hasta la fecha de corte.
- **Exclusión:** matrículas no activas y cortes sin clases o sin evaluaciones posteriores, porque no se conoce el resultado.
- **Variable por predecir:** terminar el resto del bimestre con asistencia menor de 85 % o promedio menor de 11. Solo usa datos posteriores al corte, para que la respuesta no se filtre en las entradas.

## Protocolo

Los datos se separaron por tiempo: 2024 para entrenar, 2025 para elegir el modelo y los umbrales, y 2026 para medir. Una separación al azar habría mezclado semanas del mismo estudiante y del mismo bimestre.

Se compararon cuatro métodos: el motor de reglas v0, la regresión logística, el bosque aleatorio y el *gradient boosting* con restricciones monótonas, que impiden que el riesgo baje cuando empeora una señal. La regla de elección se fijó antes de entrenar: usar la regresión logística, salvo que un modelo de árboles la superara por más de 0,02 de PR-AUC en 2025.

La métrica principal es la PR-AUC, porque los casos de riesgo son el 10,3 % de 2026. Los intervalos de 95 % se calcularon con remuestreo por estudiante, ya que las evaluaciones de una misma persona no son independientes.

# Propuesta

AYNI tiene un servicio académico y servicios independientes de IA, archivos y suscripciones.

![Arquitectura de la versión Cloud](diagramas/arquitectura-nube.png)

El flujo de una predicción es el siguiente:

1. El servicio académico resume los registros en indicadores numéricos. No envía nombres, documentos ni códigos de estudiantes, y el servicio de IA rechaza cualquier campo que no conoce.
2. El servicio de IA devuelve la probabilidad, el nivel y la contribución de cada factor. Las contribuciones suman la diferencia entre el estudiante y el caso promedio.
3. El servicio académico guarda la predicción con la versión del modelo y, si corresponde, crea una alerta para el tutor.
4. Si la IA no responde, el servicio académico calcula el riesgo con las reglas e indica qué método se usó.

La decisión siempre es de una persona: el sistema sugiere revisar, no sanciona ni modifica notas.

# Resultados

## Predicción

{{resultados-ia}}

## Servicio

Estas medidas son de la aplicación, no del modelo, y se tomaron por separado.

{{carga}}

# Discusión

El modelo ordena mejor que las reglas a los estudiantes en riesgo. La diferencia práctica está en la precisión: con una sensibilidad parecida (0,564 frente a 0,545), sus avisos de nivel alto se confirman en el 72 % de los casos, contra el 60 % de las reglas. Para un tutor son menos conversaciones innecesarias.

La regresión logística queda cerca. Si un colegio prefiriera el modelo más simple, perdería 0,035 de PR-AUC.

El resultado de la conducta es negativo y conviene decirlo así. Puede ser que la asistencia y las notas ya contengan esa información o que los datos sintéticos no reproduzcan bien la relación. Solo datos reales pueden distinguirlo. AYNI mantiene ese registro por su valor para el tutor, no porque mejore el modelo.

## Limitaciones y amenazas a la validez

{{limitaciones}}

# Conclusiones

Con datos sintéticos, un modelo de árboles monótono superó a un motor de reglas para anticipar el riesgo académico dentro del bimestre. No se demostró que la conducta y las llamadas a Dirección aporten a la predicción. Separar la IA en un servicio permitió protegerla de datos personales y reemplazarla por reglas cuando falla.

El siguiente paso es repetir el protocolo, sin cambiarlo, con datos reales autorizados y anonimizados, y medir si las alertas atendidas cambian el resultado del bimestre.

# Disponibilidad

El código, los datos sintéticos, el entrenamiento y las métricas están en https://github.com/oscarbalaa/ayni-an, carpeta `SISTEMA WEB/ayni/servicios/ia/entrenamiento`.

# Referencias

Arnold, K. E., & Pistilli, M. D. (2012). Course Signals at Purdue: Using learning analytics to increase student success. En *Proceedings of the 2nd International Conference on Learning Analytics and Knowledge* (pp. 267–270). https://doi.org/10.1145/2330601.2330666

Balfanz, R., Herzog, L., & Mac Iver, D. J. (2007). Preventing student disengagement and keeping students on the graduation path in urban middle-grades schools: Early identification and effective interventions. *Educational Psychologist, 42*(4), 223–235. https://doi.org/10.1080/00461520701621079

Breiman, L. (2001). Random forests. *Machine Learning, 45*(1), 5–32. https://doi.org/10.1023/A:1010933404324

Congreso de la República del Perú. (2011). *Ley N.° 29733, Ley de Protección de Datos Personales*. https://www.leyes.congreso.gob.pe/Documentos/Leyes/29733.pdf

Lakkaraju, H., Aguiar, E., Shan, C., Miller, D., Bhanpuri, N., Ghani, R., & Addison, K. L. (2015). A machine learning framework to identify students at risk of adverse academic outcomes. En *Proceedings of the 21th ACM SIGKDD International Conference on Knowledge Discovery and Data Mining* (pp. 1909–1918).

Lee, S., & Chung, J. Y. (2019). The machine learning-based dropout early warning system for improving the performance of dropout prediction. *Applied Sciences, 9*(15), 3093. https://doi.org/10.3390/app9153093

Lundberg, S. M., & Lee, S.-I. (2017). A unified approach to interpreting model predictions. En *Advances in Neural Information Processing Systems 30* (pp. 4765–4774).

Mell, P., & Grance, T. (2011). *The NIST definition of cloud computing* (NIST SP 800-145). https://doi.org/10.6028/NIST.SP.800-145

Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., Blondel, M., Prettenhofer, P., Weiss, R., Dubourg, V., Vanderplas, J., Passos, A., Cournapeau, D., Brucher, M., Perrot, M., & Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research, 12*, 2825–2830.

Saito, T., & Rehmsmeier, M. (2015). The precision-recall plot is more informative than the ROC plot when evaluating binary classifiers on imbalanced datasets. *PLOS ONE, 10*(3), e0118432. https://doi.org/10.1371/journal.pone.0118432

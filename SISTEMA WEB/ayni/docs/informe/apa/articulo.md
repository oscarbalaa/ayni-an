# Introducción

Un estudiante rara vez entra en riesgo de un día para otro. Antes falta más, baja en uno o dos cursos o acumula incidencias. Esos datos existen en el colegio, pero suelen estar en registros distintos, y el tutor los ve juntos cuando las notas del bimestre ya se entregaron.

Una regla fija, como «asistencia menor de 85 %», es fácil de entender y de aplicar, pero no combina señales débiles. Un modelo estadístico puede hacerlo, aunque un colegio no debería actuar sobre un número que nadie sabe explicar. A esa exigencia se suman otras de orden práctico: el servicio debe ser económico, no exponer datos de menores y seguir funcionando cuando su componente inteligente falle.

Este trabajo estudia si un modelo de aprendizaje automático identifica mejor que un motor de reglas a los estudiantes que terminarán el bimestre con asistencia menor de 85 % o promedio menor de 11, con la información disponible en las semanas 3, 5 y 7. De manera secundaria, examina si la conducta y las llamadas a Dirección aportan a la predicción y si el servicio responde con una latencia compatible con su uso en pantalla.

Las contribuciones son tres. Primero, una comparación reproducible contra las reglas que la propia aplicación ya utilizaba, y no solo contra otros modelos. Segundo, un servicio de predicción con explicaciones exactas, sin datos personales y con respaldo automático. Tercero, una arquitectura que, con el mismo código, funciona en un servidor virtual y en un despliegue multicloud.

# Trabajos relacionados

## Alerta temprana escolar

Balfanz et al. (2007) siguieron a estudiantes de escuelas de Filadelfia y encontraron que la asistencia, la conducta y la desaprobación en sexto grado anticipaban quiénes no se graduarían. Arnold y Pistilli (2012) aplicaron la idea en la universidad con Course Signals, un semáforo visible para el propio estudiante.

Con aprendizaje automático, Lakkaraju et al. (2015) argumentaron que estos modelos deben evaluarse con métricas útiles para los educadores, cuyos recursos para intervenir son limitados. Lee y Chung (2019) trabajaron con estudiantes de bachillerato de Corea del Sur y obtuvieron el mejor resultado con árboles potenciados en un escenario de clases desbalanceadas.

## Explicaciones y clases desbalanceadas

Lundberg y Lee (2017) propusieron explicar una predicción mediante contribuciones aditivas por variable. Rudin (2019) defendió que, en decisiones de alto impacto, conviene usar modelos interpretables en lugar de explicar después una caja negra. Este trabajo adopta un punto intermedio: un conjunto de árboles restringido para comportarse de forma coherente, cuyas contribuciones se calculan de manera exacta.

Cuando los casos positivos son escasos, la curva de precisión y sensibilidad describe mejor que la curva ROC lo que ocurrirá en la práctica (Saito & Rehmsmeier, 2015), motivo por el que se eligió como métrica principal.

El trabajo se distingue en tres aspectos: el nivel educativo, que abarca primaria y secundaria; el momento de la predicción, dentro del bimestre, cuando aún se puede actuar; y la comparación contra las reglas que el colegio usaría si no tuviera inteligencia artificial.

# Materiales y métodos

## Datos

El conjunto tiene 15 576 evaluaciones de 535 estudiantes entre 2024 y 2026 (@t:datos). **Los datos son sintéticos**: reproducen la estructura de un colegio peruano de primaria y secundaria y no contienen información de personas reales. Cada fila resume lo que se sabía de un estudiante en la semana 3, 5 o 7 de un bimestre.

Tabla (datos): Conjunto de datos por año.
Anchos: 1,1.4,1.5,1.9
| Año | Evaluaciones | Estudiantes | Casos de riesgo |
|---|---|---|---|
| 2024 | 5 172 | 431 | 588 (11,4 %) |
| 2025 | 5 196 | 433 | 540 (10,4 %) |
| 2026 | 5 208 | 434 | 539 (10,3 %) |
| Total | 15 576 | 535 | 1 667 (10,7 %) |
Nota: Datos sintéticos. Un estudiante puede aparecer en varios años.

Se incluyeron las matrículas activas con al menos una clase registrada hasta la fecha de corte. Se excluyeron las matrículas no activas y los cortes sin clases o sin evaluaciones posteriores, porque no se conoce su resultado.

## Variable por predecir

Sea $A_i$ el porcentaje de asistencia y $G_i$ el promedio, sobre 20, del estudiante *i* en el resto del bimestre, es decir, después de la fecha de corte. El resultado se define como

Ecuacion: objetivo

Usar solo lo ocurrido después del corte evita que la respuesta se filtre en las variables de entrada.

## Variables de entrada

El modelo recibe catorce valores numéricos: asistencia del bimestre, de las dos últimas semanas y del bimestre previo; tardanzas; promedio, promedio más bajo, tendencia, tareas no entregadas y promedio del bimestre previo; incidencias y su gravedad en 45 días; llamadas a Dirección y citas al apoderado en 60 días; y la semana del corte. Los valores ausentes se completan con la mediana del entrenamiento.

## Métodos comparados

**Motor de reglas.** Es la línea base y equivale a lo que el colegio tendría sin inteligencia artificial. Asigna un nivel según umbrales de asistencia, promedio, tareas pendientes y descenso de notas.

**Regresión logística.** Es el modelo estadístico más simple, probado con tres niveles de regularización.

**Bosque aleatorio** (Breiman, 2001) y **árboles potenciados por gradiente** (Friedman, 2001), con 200 árboles, tasa de aprendizaje de 0,05 y hasta 15 hojas, implementados con scikit-learn (Pedregosa et al., 2011). A los segundos se les impusieron restricciones monótonas: el riesgo no puede bajar cuando empeora una señal. En adelante se los llama árboles monótonos y, en las figuras, *boosting* monótono.

## Explicación de cada predicción

Cada árbol parte del caso promedio y suma o resta riesgo en cada división. Al acumular esos cambios según la variable que decide cada división se obtiene una descomposición exacta de la predicción:

Ecuacion: aditiva

donde $p_i$ es la probabilidad estimada, $φ_0$ el valor del caso promedio y $φ_{ij}$ la contribución de la variable *j* para el estudiante *i*. A diferencia de los valores de Lundberg y Lee (2017), no promedia todos los órdenes posibles de las variables, por lo que depende de la estructura de los árboles; a cambio, se calcula en un solo recorrido.

## Protocolo y métricas

Los datos se separaron por tiempo: 2024 para entrenar, 2025 para elegir el modelo y los umbrales, y 2026 para medir. Una partición al azar habría mezclado semanas del mismo estudiante. La regla de elección se fijó antes de entrenar: usar la regresión logística, salvo que un modelo de árboles la superara por más de 0,02 de PR-AUC en 2025.

La métrica principal es el área bajo la curva de precisión y sensibilidad (PR-AUC). Con *P* la precisión y *S* la sensibilidad, se informan además

Ecuacion: metricas

donde BS es el puntaje de Brier (1950), que mide la calidad de las probabilidades y es mejor cuanto menor. El umbral del nivel alto es el de mejor $F_1$ en 2025.

Los intervalos de 95 % se obtuvieron con remuestreo por estudiante, porque las evaluaciones de una misma persona no son independientes. Los aciertos de ambos métodos se compararon con la prueba exacta de McNemar (1947).

# Plataforma

AYNI tiene un servicio académico y servicios independientes de inteligencia artificial, archivos y suscripciones. La @f:arquitectura muestra la versión para varios colegios, repartida entre dos proveedores de nube. Google Cloud ejecuta los servicios en Cloud Run y guarda los datos en Cloud SQL. Amazon Web Services (AWS) guarda los archivos en S3. El servicio de archivos accede a S3 con su identidad de Google y recibe credenciales temporales, de modo que no se almacenan claves de AWS. Si S3 no está disponible, se interrumpe la carga y descarga de archivos, pero no la predicción. Una segunda versión, para un solo colegio, ejecuta el mismo código en un servidor virtual.

![Arquitectura de la plataforma en la versión para varios colegios. Google Cloud ejecuta los servicios y la base de datos; Amazon S3 guarda los archivos. El servicio de inteligencia artificial es interno y no se conecta con la base de datos.](diagramas/arquitectura-nube.png){arquitectura completa}

El servicio académico resume los registros en indicadores numéricos y los envía sin nombres, documentos ni códigos; el servicio de inteligencia artificial rechaza cualquier campo que no figure en su contrato. La respuesta se guarda con la versión del modelo y, si corresponde, genera una alerta para el tutor con sus factores. Cuando el servicio no responde, el riesgo se calcula con las reglas y se registra qué método se usó.

La decisión siempre es de una persona: el sistema sugiere revisar un caso, pero no sanciona ni modifica notas.

# Resultados

## Elección del modelo

En 2025, la regresión logística obtuvo una PR-AUC de 0,667; el bosque aleatorio, 0,708, y los árboles monótonos, 0,707. La ganancia de 0,040 superó el margen fijado. Entre los dos últimos, prácticamente empatados, se eligió el monótono por la coherencia de sus explicaciones y su menor tamaño.

## Desempeño en 2026

La @t:desempeno resume los resultados con los datos de prueba. La PR-AUC del modelo fue de 0,658 (IC 95 %: 0,563 a 0,735) y superó a la de las reglas por entre 0,156 y 0,223. Las curvas de la @f:curvas muestran que la ventaja se mantiene en casi todo el rango de sensibilidad.

Tabla (desempeno): Desempeño con los datos de 2026 (n = 5 208; 539 casos).
Anchos: 2.1,1,1,1,1,1,1
| Método | PR-AUC | ROC-AUC | Brier | *P* | *S* | *F*₁ |
|---|---|---|---|---|---|---|
| Reglas | 0,465 | 0,788 | 0,071 | 0,602 | 0,545 | 0,573 |
| Regresión logística | 0,623 | 0,841 | 0,058 | 0,684 | 0,547 | 0,608 |
| **Árboles monótonos** | **0,658** | **0,850** | **0,055** | **0,719** | **0,564** | **0,632** |
| Sin conducta ni Dirección | 0,651 | 0,847 | 0,055 | 0,710 | 0,562 | 0,627 |
Nota: Datos sintéticos. P, S y F₁ corresponden al nivel alto.

![Curvas de precisión y sensibilidad en 2026. Datos sintéticos.](diagramas/art-curvas.png){curvas}

En el nivel alto, el modelo detectó 304 casos y las reglas, 294. Los avisos equivocados bajaron de 194 a 119. La diferencia de precisión fue de 0,116 (IC 95 %: 0,064 a 0,178), mientras que la de sensibilidad fue de 0,019, con un intervalo que incluye el cero (−0,029 a 0,062).

La prueba de McNemar sobre los aciertos favorece al modelo: acertó en 159 evaluaciones en que las reglas fallaron, frente a 74 en el caso contrario (*p* < 0,001). Restringida a los casos de riesgo, la diferencia no es significativa (41 frente a 31; *p* = 0,29).

## Calibración

La @f:calibracion compara la probabilidad estimada con la proporción observada. Ambas coinciden de manera aproximada: donde el modelo estimó en promedio 0,50, ocurrió el 51 % de las veces, y donde estimó 0,91, el 94 %. En el tramo de 0,6 a 0,8 el modelo sobrestima: 0,71 frente a 0,64.

![Calibración del modelo en 2026. La diagonal representa la coincidencia perfecta. Datos sintéticos.](diagramas/art-calibracion.png){calibracion}

## Contribución de las variables

Los promedios concentran el 46 % de la contribución media y la asistencia, el 24 % (@f:factores). La conducta reúne el 14 % y las llamadas a Dirección, el 2 %. Sin embargo, al retirar ambas, la PR-AUC pasa de 0,658 a 0,651, y el intervalo de su aporte incluye el cero (−0,001 a 0,015). Que el modelo use una variable no demuestra que la necesite.

![Contribución media absoluta de cada grupo de variables, en unidades logit. Datos sintéticos.](diagramas/art-factores.png){factores}

## Anticipación y generalización

La PR-AUC fue de 0,634 en la semana 3, 0,628 en la 5 y 0,698 en la 7. El modelo no avisó antes que las reglas: de los 204 casos evaluados en la semana 7, ya había señalado a 86 en la semana 3 y las reglas, a 90. Con los estudiantes que no aparecían en el entrenamiento (n = 624), la PR-AUC bajó a 0,592.

## Desempeño del servicio

Estas medidas describen la aplicación, no el modelo, y se tomaron por separado en un equipo de desarrollo de 8 hilos. El servicio de inteligencia artificial evaluó a los 535 estudiantes del colegio piloto en 0,23 s. La operación completa, que incluye reunir los indicadores y guardar los resultados, tomó 8,3 s. La prueba de carga de la plataforma registró 41 185 peticiones sin errores. 

Las dos instalaciones se publicaron el 23 de diciembre de 2026 y se midieron desde una computadora del equipo, con 60 peticiones seguidas por ruta y sin errores (@t:latencia). Son tiempos de respuesta de la aplicación, no de la predicción, e incluyen la conexión a internet.

Tabla (latencia): Latencia de las instalaciones publicadas, en milisegundos.
Anchos: 1.7,1.5,0.8,0.8,1
| Instalación | Ruta | p50 | p95 | Máximo |
|---|---|---|---|---|
| Servidor virtual | Estado | 114 | 122 | 142 |
| Servidor virtual | Institución | 118 | 155 | 177 |
| Google Cloud | Estado | 292 | 318 | 383 |
| Google Cloud | Institución | 309 | 419 | 1 282 |
Nota: Una petición a la vez; no es una prueba de carga.

# Discusión

El modelo ordena mejor que las reglas a los estudiantes en riesgo, pero la forma de esa mejora importa más que su tamaño. No encuentra muchos más casos ni los encuentra antes: se equivoca menos al señalarlos. Sus avisos de nivel alto se confirman en el 72 % de las ocasiones, contra el 60 % de las reglas. Para un tutor con poco tiempo, eso significa menos conversaciones innecesarias y más motivos para confiar en el aviso.

La regresión logística queda cerca. Un colegio que prefiriera el modelo más simple perdería 0,035 de PR-AUC, un costo razonable a cambio de coeficientes que caben en una hoja.

El resultado sobre la conducta contrasta con el de Balfanz et al. (2007), que la hallaron relevante. Hay dos explicaciones posibles: que la asistencia y las notas ya contengan esa información, o que los datos sintéticos no reproduzcan bien la relación. Solo los datos reales pueden distinguirlas. La plataforma mantiene el registro por su valor para el tutor, no porque mejore el modelo.

Aun sumando los niveles medio y alto, el sistema deja sin aviso al 30 % de los casos. La ausencia de una alerta no debe interpretarse como señal de que el estudiante está bien.

## Limitaciones

**Datos sintéticos.** Quien los generó puso parte de las relaciones entre las variables, de modo que los resultados no pueden trasladarse a estudiantes reales. **Prueba consultada más de una vez.** Después de la primera corrida se cambiaron el tipo de árboles y el umbral medio usando solo 2025, pero ya se conocían cifras de 2026; el resultado puede ser algo optimista. **Dependencia.** La prueba de McNemar supone observaciones independientes y aquí cada estudiante aporta varias, por lo que sus valores *p* son aproximados. **Una sola institución.** No se evaluaron colegios de otro tamaño. **Efecto no medido.** Se sabe si el modelo acierta, no si avisar mejora las notas. Tampoco se evaluó con tutores si las explicaciones coinciden con su criterio. **Servicio en la nube.** No se midieron la predicción ni el uso simultáneo en las instalaciones publicadas.

# Conclusiones

Con datos sintéticos, un conjunto de árboles monótonos superó a un motor de reglas para identificar el riesgo académico dentro del bimestre. La ventaja está en la precisión de los avisos; no se demostró una mayor sensibilidad ni una detección más temprana, y tampoco que la conducta y las llamadas a Dirección aporten a la predicción.

Separar la predicción en un servicio propio permitió impedir que reciba datos personales y reemplazarlo por reglas cuando falla. El mismo código funciona en un servidor virtual y repartido entre dos nubes. El siguiente paso es repetir el protocolo, sin cambiarlo, con datos reales autorizados y anonimizados, y medir si las alertas atendidas cambian el resultado del bimestre.

## !Contribución de los autores

**O. I. Balarezo Castañeda:** software, arquitectura y despliegue, coordinación. **L. S. Camargo Herrera:** validación y pruebas. **S. S. Flores García:** diseño de interfaces y visualización. **J. G. Núñez Chávez:** documentación y diagramas. **J. Ramírez Aranda:** investigación y redacción del borrador.

## !Disponibilidad de datos y código

El código, los datos sintéticos, el guion de entrenamiento y las métricas están en https://github.com/oscarbalaa/ayni-an, carpeta *servicios/ia/entrenamiento*. La semilla es fija y la huella del conjunto se guarda con los resultados.

## !Consideraciones éticas

No participaron personas ni se utilizaron datos personales. Un estudio con estudiantes reales requeriría la autorización de la institución y de las familias, conforme a la Ley N.° 29733 (Congreso de la República del Perú, 2011).

## !Conflicto de intereses y financiamiento

Los autores desarrollaron la plataforma evaluada como proyecto del curso Aplicaciones en la Nube. El trabajo no recibió financiamiento externo.

## !Uso de inteligencia artificial generativa

Los autores utilizaron herramientas de inteligencia artificial como apoyo en la programación y en la redacción. Revisaron el contenido y asumen la responsabilidad por él.

## !Referencias

Ref: Arnold, K. E., & Pistilli, M. D. (2012). Course Signals at Purdue: Using learning analytics to increase student success. *Proceedings of the 2nd International Conference on Learning Analytics and Knowledge*, 267–270. https://doi.org/10.1145/2330601.2330666

Ref: Balfanz, R., Herzog, L., & Mac Iver, D. J. (2007). Preventing student disengagement and keeping students on the graduation path in urban middle-grades schools: Early identification and effective interventions. *Educational Psychologist, 42*(4), 223–235. https://doi.org/10.1080/00461520701621079

Ref: Breiman, L. (2001). Random forests. *Machine Learning, 45*(1), 5–32. https://doi.org/10.1023/A:1010933404324

Ref: Brier, G. W. (1950). Verification of forecasts expressed in terms of probability. *Monthly Weather Review, 78*(1), 1–3.

Ref: Congreso de la República del Perú. (2011). *Ley N.° 29733, Ley de Protección de Datos Personales*. https://www.leyes.congreso.gob.pe/Documentos/Leyes/29733.pdf

Ref: Friedman, J. H. (2001). Greedy function approximation: A gradient boosting machine. *The Annals of Statistics, 29*(5), 1189–1232. https://doi.org/10.1214/aos/1013203451

Ref: Lakkaraju, H., Aguiar, E., Shan, C., Miller, D., Bhanpuri, N., Ghani, R., & Addison, K. L. (2015). A machine learning framework to identify students at risk of adverse academic outcomes. *Proceedings of the 21th ACM SIGKDD International Conference on Knowledge Discovery and Data Mining*, 1909–1918. https://doi.org/10.1145/2783258.2788620

Ref: Lee, S., & Chung, J. Y. (2019). The machine learning-based dropout early warning system for improving the performance of dropout prediction. *Applied Sciences, 9*(15), 3093. https://doi.org/10.3390/app9153093

Ref: Lundberg, S. M., & Lee, S.-I. (2017). A unified approach to interpreting model predictions. *Advances in Neural Information Processing Systems, 30*, 4765–4774.

Ref: McNemar, Q. (1947). Note on the sampling error of the difference between correlated proportions or percentages. *Psychometrika, 12*(2), 153–157. https://doi.org/10.1007/BF02295996

Ref: Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., Blondel, M., Prettenhofer, P., Weiss, R., Dubourg, V., Vanderplas, J., Passos, A., Cournapeau, D., Brucher, M., Perrot, M., & Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research, 12*, 2825–2830.

Ref: Rudin, C. (2019). Stop explaining black box machine learning models for high stakes decisions and use interpretable models instead. *Nature Machine Intelligence, 1*(5), 206–215. https://doi.org/10.1038/s42256-019-0048-x

Ref: Saito, T., & Rehmsmeier, M. (2015). The precision-recall plot is more informative than the ROC plot when evaluating binary classifiers on imbalanced datasets. *PLOS ONE, 10*(3), e0118432. https://doi.org/10.1371/journal.pone.0118432

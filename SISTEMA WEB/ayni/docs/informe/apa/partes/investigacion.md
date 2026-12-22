## Componente evaluado y pregunta

La investigación evalúa una funcionalidad del producto: la predicción de riesgo académico con factores explicados. La propuesta presentada en la Unidad I se refinó hasta llegar a la siguiente pregunta: ¿un modelo de aprendizaje automático identifica mejor que un motor de reglas a los estudiantes que terminarán el bimestre con asistencia menor de 85 % o promedio menor de 11, con lo que se sabe en las semanas 3, 5 y 7?

Se plantean además dos preguntas secundarias: si la conducta y las llamadas a Dirección aportan a la predicción, y si el servicio responde con una latencia que permita usarlo en pantalla.

## Antecedentes

Balfanz et al. (2007) siguieron a estudiantes de escuelas de Filadelfia y encontraron que la asistencia, la conducta y la desaprobación en sexto grado anticipaban quiénes no se graduarían. Arnold y Pistilli (2012) aplicaron la idea en Course Signals, con un semáforo que el propio estudiante veía.

Con aprendizaje automático, Lakkaraju et al. (2015) argumentaron que estos modelos deben evaluarse con métricas útiles para los educadores, que cuentan con recursos limitados para intervenir. Lee y Chung (2019) trabajaron con estudiantes de bachillerato de Corea del Sur y obtuvieron el mejor resultado con árboles potenciados en un escenario de clases desbalanceadas.

Estos trabajos dejan un espacio que AYNI ocupa: la predicción dentro del bimestre, cuando todavía se puede actuar, en primaria y secundaria, y frente a las reglas que el colegio usaría si no tuviera inteligencia artificial.

## Datos

El conjunto tiene 15 576 evaluaciones de 535 estudiantes entre 2024 y 2026. **Los datos son sintéticos.** Provienen del conjunto que preparó el grupo con la estructura del colegio piloto, al que se agregaron incidencias y llamadas a Dirección, también sintéticas. No contienen información de personas reales. Cada fila resume lo que se sabía de un estudiante en la semana 3, 5 o 7 de un bimestre, y su resultado se calcula solo con lo ocurrido después de esa fecha, para que la respuesta no se filtre en las entradas. La @t:conjunto presenta la distribución.

Tabla (conjunto): Conjunto de datos por año y uso
Anchos: 1,1.4,1.2,1.4,3
| Año | Evaluaciones | Estudiantes | Casos de riesgo | Uso |
|---|---|---|---|---|
| 2024 | 5 172 | 431 | 588 (11,4 %) | Entrenamiento |
| 2025 | 5 196 | 433 | 540 (10,4 %) | Elección del modelo y de los umbrales |
| 2026 | 5 208 | 434 | 539 (10,3 %) | Prueba |
| **Total** | **15 576** | **535** | **1 667 (10,7 %)** | |
Nota: Elaboración propia. Datos sintéticos. El total de estudiantes no es la suma, porque la mayoría aparece en más de un año.

**Criterios de inclusión.** Matrículas activas con al menos una clase registrada hasta la fecha de corte. **Criterios de exclusión.** Matrículas no activas y cortes sin clases o sin evaluaciones posteriores, porque no se conoce su resultado.

## Líneas base

Se utilizan dos. La primera es el motor de reglas de la Unidad I, que es lo que el colegio tendría sin inteligencia artificial y, por tanto, la comparación que importa para decidir si el modelo vale la pena. La segunda es la regresión logística, el modelo estadístico más simple, que permite saber si la complejidad de los árboles se justifica.

## Protocolo experimental

Los datos se separan por tiempo, y no al azar: una partición al azar mezclaría semanas del mismo estudiante y del mismo bimestre, y daría un resultado irreal. La regla de elección se fijó antes de entrenar: usar la regresión logística, salvo que un modelo de árboles la superara por más de 0,02 de PR-AUC en 2025. La @t:protocolo resume el diseño.

Tabla (protocolo): Diseño del experimento
Anchos: 1.7,5.6
| Elemento | Definición |
|---|---|
| Tipo de estudio | Comparación de clasificadores sobre los mismos casos, con datos sintéticos |
| Candidatos | Regresión logística con tres niveles de regularización, bosque aleatorio (Breiman, 2001) y *gradient boosting* con restricciones monótonas |
| Partición | 2024 para entrenar, 2025 para elegir, 2026 para medir |
| Métrica principal | PR-AUC |
| Métricas secundarias | ROC-AUC, puntaje de Brier, precisión, sensibilidad y F1 |
| Umbrales | Nivel alto: el de mejor F1 en 2025. Niveles medio y alto juntos: como máximo el 20 % de las evaluaciones, lo que un tutor puede revisar |
| Incertidumbre | Intervalos de 95 % con remuestreo por estudiante, porque las evaluaciones de una misma persona no son independientes |
| Métricas de la nube, aparte | Latencia p50, p95 y p99, peticiones por segundo y errores |
| Reproducción | `servicios/ia/entrenamiento/entrenar.py`, con semilla fija. La huella SHA-256 del conjunto queda en `metricas.json` |

La precisión es la proporción de avisos que se confirman; la sensibilidad, la proporción de casos de riesgo que recibieron aviso; F1 es la media armónica de ambas. El puntaje de Brier mide la distancia entre la probabilidad estimada y lo ocurrido, y es mejor cuanto más se acerca a cero.

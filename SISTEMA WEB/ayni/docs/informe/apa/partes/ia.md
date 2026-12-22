## Objetivo funcional

El componente de inteligencia artificial avisa, en las semanas 3, 5 y 7 de cada bimestre, qué estudiantes probablemente lo terminarán con una asistencia menor de 85 % o con un promedio menor de 11, y explica por qué. Su destinatario es el tutor. El sistema orienta una revisión: no decide, no sanciona y no modifica notas.

Este objetivo corresponde al caso funcional que la guía del curso asigna a los proyectos educativos: procesar información académica de prueba, generar un nivel de riesgo con factores explicativos y proteger los datos personales.

## Modelo elegido

El modelo es un conjunto de 200 árboles de decisión potenciados por gradiente (*gradient boosting*), entrenado con scikit-learn (Pedregosa et al., 2011). Se le impusieron restricciones monótonas: el riesgo nunca puede bajar cuando empeora una señal. Sin ellas, un modelo podría aprender de una coincidencia que faltar más reduce el riesgo, y mostrarle esa explicación a un tutor destruiría la confianza en el sistema.

Una vez entrenado, el modelo se exporta a un archivo JSON con los cortes y los valores de cada árbol. El servicio lo evalúa con unas pocas líneas de Python, sin depender de scikit-learn, lo que mantiene la imagen en 202 MB y permite auditar el resultado. El propio guion de entrenamiento comprueba que ambos cálculos coincidan.

Se descartó el uso de un modelo de lenguaje por API. La tarea consiste en clasificar datos tabulares, para la que los árboles son adecuados y mucho más baratos, y habría exigido enviar información de menores a un tercero.

## Datos de entrada y de salida

La entrada son catorce valores por estudiante, ninguno de los cuales lo identifica (@t:senales). La salida contiene la probabilidad, el nivel (alto, medio o bajo) y la contribución de cada factor.

Tabla (senales): Señales que recibe el servicio de inteligencia artificial
Anchos: 1.2,5
| Grupo | Señales |
|---|---|
| Asistencia | Porcentaje del bimestre, porcentaje de las dos últimas semanas, tardanzas y asistencia del bimestre previo |
| Rendimiento | Promedio, promedio más bajo, tendencia, tareas no entregadas y promedio del bimestre previo |
| Conducta | Número de incidencias y gravedad acumulada, en los últimos 45 días |
| Dirección | Llamadas a Dirección y citas al apoderado, en los últimos 60 días |
| Tiempo | Semana del bimestre |

La explicación es exacta y no una aproximación. Cada árbol parte del caso promedio y suma o resta riesgo en cada pregunta; al acumular esos cambios por señal se obtiene la contribución de cada una, y su suma reproduce la predicción:

```
# servicios/ia/app/modelo.py
while var[n] >= 0:
    hijo = izq[n] if x[var[n]] <= corte[n] else der[n]
    aporte[var[n]] += valor[hijo] - valor[n]
    n = hijo
```

## Cómo lo ve el tutor

La pantalla traduce las contribuciones a puntos de probabilidad y a frases en español, como «Asistencia de 78,5 % en el bimestre». La @f:detalle-alerta muestra una alerta con sus factores y las acciones recomendadas. El tutor registra desde ahí su intervención y, cuando corresponde, cierra la alerta con una justificación.

![Detalle de una alerta con los factores que explican el riesgo](../manual/capturas/pc/51-admin-detalle-alerta.png){detalle-alerta alto=0.95}
Nota: Captura del sistema implementado, con datos sintéticos.

## Registro de llamadas a Dirección

Para que la conducta formara parte del análisis fue necesario registrar un dato que el colegio no guardaba: cuántas veces un estudiante es enviado a Dirección. El módulo nuevo (@f:llamadas) anota la fecha, el motivo, el acuerdo y si se citó al apoderado, y muestra cuántas llamadas acumula cada estudiante en el año. Cada registro alimenta las señales del modelo.

![Registro de llamadas a Dirección](../manual/capturas/pc/54-admin-llamadas.png){llamadas alto=0.8}
Nota: Captura del sistema implementado, con datos sintéticos.

## Persistencia y trazabilidad

Cada evaluación se guarda con la versión del modelo, la probabilidad, los factores, la fecha y el bimestre, en las tablas `modelo_ml`, `prediccion_riesgo` y `factor_riesgo` que la Unidad I dejó preparadas. La alerta conserva además quién la atendió y qué hizo. Es posible, por tanto, responder meses después por qué se avisó algo y con qué modelo.

## Errores, privacidad y limitaciones

**Tratamiento de errores.** Si el servicio no responde o el plan agotó sus predicciones, AYNI recurre al motor de reglas de la Unidad I y lo indica en la alerta. Los valores que faltan se completan con la mediana del conjunto de entrenamiento.

**Protección de datos.** El servicio no recibe nombres, documentos ni códigos de estudiante, rechaza cualquier campo que no figure en el contrato y no guarda lo que recibe. En sus registros solo quedan totales por nivel.

**Limitaciones.** El modelo se entrenó con **datos sintéticos**. Demuestra que el proceso funciona de principio a fin, pero no que acierte con estudiantes reales. Antes de usarlo en un colegio es necesario volver a medirlo con sus datos, con autorización y anonimizados.

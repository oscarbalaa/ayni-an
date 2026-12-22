## Elección del modelo

La @t:eleccion compara los candidatos con los datos de 2025. El mejor modelo de árboles superó a la regresión logística por 0,040 de PR-AUC, por encima del margen de 0,02 fijado de antemano, de modo que la regla llevó a usar árboles. El bosque aleatorio y el *boosting* monótono empataron en la práctica; se eligió el segundo porque sus explicaciones son coherentes y ocupa menos espacio.

Tabla (eleccion): Comparación de candidatos con los datos de 2025
| Método | PR-AUC | ROC-AUC |
|---|---|---|
| Motor de reglas v0 | 0,501 | 0,808 |
| Regresión logística | 0,667 | 0,879 |
| Bosque aleatorio | 0,708 | 0,885 |
| *Boosting* monótono | 0,707 | 0,887 |
Nota: Elaboración propia. Datos sintéticos. De la regresión logística se muestra la mejor de tres regularizaciones.

## Resultados en 2026

El modelo se volvió a entrenar con 2024 y 2025, y se midió una vez fijados sus umbrales con 5 208 evaluaciones de 2026, de las que 539 son casos de riesgo (@t:resultados y @f:curvas).

Tabla (resultados): Desempeño de cada método con los datos de 2026
Anchos: 2.2,1,1,0.9,1,1.1,0.8
| Método | PR-AUC | ROC-AUC | Brier | Precisión | Sensibilidad | F1 |
|---|---|---|---|---|---|---|
| Motor de reglas v0 | 0,465 | 0,788 | 0,071 | 0,602 | 0,545 | 0,573 |
| Regresión logística | 0,623 | 0,841 | 0,058 | 0,684 | 0,547 | 0,608 |
| **Boosting monótono** | **0,658** | **0,850** | **0,055** | **0,719** | **0,564** | **0,632** |
Nota: Elaboración propia. Datos sintéticos. La precisión, la sensibilidad y F1 corresponden al nivel alto. Intervalo de 95 % de la PR-AUC del *boosting*: de 0,563 a 0,735.

![Curvas de precisión y sensibilidad en 2026](diagramas/ia-curvas.png){curvas ancho=13.5}
Nota: Elaboración propia. Datos sintéticos.

La PR-AUC del modelo supera a la de las reglas, con una diferencia que va de 0,156 a 0,223 (intervalo de 95 %). Conviene precisar en qué consiste la mejora. La @t:confusion muestra que, en el nivel alto, ambos métodos detectan una cantidad parecida de casos: 304 el modelo y 294 las reglas. La diferencia está en los avisos equivocados, que bajan de 194 a 119.

Tabla (confusion): Matriz de confusión del nivel alto en 2026
Anchos: 2.2,1.3,1.3,1.3,1.4
| Método | Casos detectados | Avisos equivocados | Casos no detectados | Sin riesgo y sin aviso |
|---|---|---|---|---|
| Motor de reglas v0 | 294 | 194 | 245 | 4 475 |
| *Boosting* monótono | 304 | 119 | 235 | 4 550 |
Nota: Elaboración propia. Datos sintéticos; 5 208 evaluaciones y 539 casos.

## Contraste de las hipótesis de la Unidad I

La propuesta inicial formuló hipótesis medibles. La @t:hipotesis las contrasta con lo observado, incluidas las que no se cumplieron.

Tabla (hipotesis): Contraste de las hipótesis planteadas en la Unidad I
Anchos: 2.4,3.8,1.3
| Hipótesis | Resultado observado | Conclusión |
|---|---|---|
| El modelo tiene una medida F1 mayor que las reglas | 0,632 frente a 0,573. En aciertos, solo el modelo acierta en 159 evaluaciones y solo las reglas en 74 (McNemar exacta, p < 0,001) | Se cumple |
| La asistencia, la tendencia y las entregas son las señales de mayor contribución | Pesan más los promedios (46 %) y la asistencia (24 %); la tendencia aporta 5 % y las tareas no entregadas, 3 % | Se cumple en parte |
| La sensibilidad es al menos 10 puntos mayor | 1,9 puntos mayor, con un intervalo de −2,9 a 6,2; McNemar entre los casos, p = 0,29 | No se cumple |
| Detecta al menos dos semanas antes | De 204 casos en la semana 7, el modelo ya avisaba de 86 en la semana 3 y las reglas, de 90 | No se cumple |
| El 80 % de las explicaciones son coherentes para los tutores y tardan menos de un segundo | 0,23 s para evaluar a todo el colegio piloto. La revisión con tutores no se realizó | Pendiente en parte |
Nota: Elaboración propia, con `servicios/ia/entrenamiento/analisis.py`. Datos sintéticos. La prueba de McNemar trata las evaluaciones como independientes, aunque un estudiante aporta varias; los intervalos sí remuestrean por estudiante.

La lectura honesta es que el modelo no encuentra muchos más estudiantes ni los encuentra antes: se equivoca menos al señalarlos. La precisión sube 11,6 puntos, con un intervalo de 6,4 a 17,8. Para un tutor, eso significa menos conversaciones innecesarias y más confianza en el aviso.

## Resultados por semana, por grupo y sin conducta

La @f:comparacion descompone el resultado. La PR-AUC es de 0,634 en la semana 3, 0,628 en la 5 y 0,698 en la 7. Con los estudiantes que el modelo nunca había visto baja a 0,592, que es la cifra más cercana a lo que ocurriría en otro colegio.

![PR-AUC por método, por semana y con estudiantes nuevos](diagramas/ia-comparacion.png){comparacion ancho=13.5}
Nota: Elaboración propia. Datos sintéticos.

Quitar la conducta y las llamadas a Dirección apenas cambia el resultado: de 0,658 a 0,651. El intervalo de su aporte va de −0,001 a 0,015 e incluye el cero, de modo que **no se demostró que mejoren la predicción** con estos datos. Se conservan porque el colegio las pidió como contexto y porque el modelo no empeora.

Si se consideran juntos los niveles alto y medio, el sistema detecta el 70 % de los casos con una precisión de 39 %. Queda, por tanto, un 30 % de casos sin ningún aviso, y la ausencia de una alerta no significa que un estudiante esté bien.

## Limitaciones y amenazas a la validez

- **Datos sintéticos.** Quien los generó puso parte de las relaciones entre las variables. Los resultados no pueden trasladarse a estudiantes reales.
- **El año de prueba se consultó más de una vez.** Después de la primera corrida se cambió el tipo de árboles y el umbral medio usando solo 2025, pero ya se conocían cifras de 2026. El resultado puede ser algo optimista.
- **Los mismos estudiantes aparecen en varios años.** Por eso se informa aparte el resultado con estudiantes nuevos.
- **Una sola institución.** No se evaluó con colegios de otro tamaño.
- **No se midió el efecto.** Se sabe si el modelo acierta, no si avisar mejora las notas o la asistencia.
- **Privacidad.** El servicio no recibe datos personales, pero un conjunto real necesitaría autorización de los apoderados y anonimización.

**Elección del modelo, con datos de 2025:**

| Método | PR-AUC | ROC-AUC |
|---|---|---|
| Motor de reglas v0 | 0,501 | 0,808 |
| Regresión logística | 0,667 | 0,879 |
| Bosque aleatorio | 0,708 | 0,885 |
| Boosting monótono | 0,707 | 0,887 |

La regla fijada antes de entrenar decía usar la regresión logística, salvo que un modelo de árboles la superara por más de 0,02. La diferencia fue 0,040. Entre los dos modelos de árboles, casi empatados, se eligió el monótono porque sus explicaciones son coherentes.

**Medición, con datos de 2026 (5 208 evaluaciones, 539 casos):**

| Método | PR-AUC | ROC-AUC | Brier | Precisión | Sensibilidad | F1 |
|---|---|---|---|---|---|---|
| Motor de reglas v0 | 0,465 | 0,788 | 0,071 | 0,602 | 0,545 | 0,573 |
| Regresión logística | 0,623 | 0,841 | | | | |
| **Boosting monótono** | **0,658** | **0,850** | **0,055** | **0,719** | **0,564** | **0,632** |

![Curvas de precisión y sensibilidad en 2026](diagramas/ia-curvas.png)

- **El modelo supera a las reglas:** la diferencia de PR-AUC va de +0,156 a +0,223 (IC 95 %).
- **A más semanas, mejor:** 0,634 en la semana 3, 0,628 en la 5 y 0,698 en la 7.
- **Conducta y llamadas a Dirección:** aportan entre −0,001 y +0,015. El intervalo incluye el cero, así que **no se demostró que mejoren la predicción** con estos datos.
- **Con estudiantes que nunca vio:** la PR-AUC baja a 0,592. Es la cifra más cercana a lo que ocurriría en otro colegio.
- **Con los niveles alto y medio juntos:** detecta el 70 % de los casos con una precisión de 39 %.

![Resultado del modelo por semana y sin conducta](diagramas/ia-comparacion.png)

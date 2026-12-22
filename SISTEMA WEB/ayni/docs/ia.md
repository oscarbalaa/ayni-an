# Ficha del modelo de riesgo académico

| | |
|---|---|
| Uso previsto | Avisar al tutor qué estudiantes conviene revisar en las semanas 3, 5 y 7 de cada bimestre |
| Uso no permitido | Decidir sanciones, matrículas o notas; comparar docentes; usarlo sin revisión de una persona |
| Algoritmo | Árboles potenciados por gradiente con restricciones monótonas |
| Datos | **Sintéticos**: 15 576 evaluaciones de 535 estudiantes, 2024 a 2026 |
| Qué predice | Terminar el resto del bimestre con asistencia menor de 85 % o promedio menor de 11 |
| Entrenamiento | `servicios/ia/entrenamiento/entrenar.py`; resultados en `resultados/metricas.json` |

## Protocolo

- **Separación por tiempo:** 2024 para entrenar, 2025 para elegir modelo y umbrales, 2026 para medir.
- **Baseline:** el motor de reglas v0 de la Unidad I, que es lo que AYNI haría sin IA. También se compara con regresión logística.
- **Métrica principal:** PR-AUC, porque los casos de riesgo son pocos (539 de 5 208 en 2026). Se informan además ROC-AUC, Brier, precisión, sensibilidad y F1.
- **Intervalos:** remuestreo por estudiante (*bootstrap*), 95 %.
- **Regla de elección:** la regresión logística, más simple, salvo que un modelo de árboles la supere por más de 0,02 de PR-AUC en 2025.

## Resultados en 2026

| Método | PR-AUC | ROC-AUC | Precisión (alto) | Sensibilidad (alto) | F1 |
|---|---|---|---|---|---|
| Motor de reglas v0 | 0,465 | 0,788 | 0,602 | 0,545 | 0,573 |
| Regresión logística | 0,623 | 0,841 | | | |
| **Boosting monótono (en uso)** | **0,658** | **0,850** | **0,719** | **0,564** | **0,632** |

- PR-AUC del modelo: IC 95 % de 0,563 a 0,735. Ventaja sobre las reglas: de +0,156 a +0,223.
- Juntando los niveles alto y medio: precisión 0,386 y sensibilidad 0,701.
- Solo con estudiantes que el modelo nunca vio: PR-AUC 0,592.
- **Conducta y llamadas a Dirección:** sin ellas la PR-AUC es 0,651. El aporte es de −0,001 a +0,015, un intervalo que **incluye el cero**: con estos datos no se puede afirmar que mejoren la predicción. Se conservan porque el colegio las pide como contexto y el modelo no empeora.

## Lo que hay que saber antes de creer estos números

1. **Los datos son sintéticos.** Las relaciones entre variables las puso, en parte, quien generó los datos. Miden que el proceso funciona, no el acierto con estudiantes reales.
2. **El año 2026 se miró más de una vez.** Tras la primera corrida se corrigieron el tipo de árboles y el umbral medio usando 2025, pero ya se conocían resultados de 2026. Por eso las cifras pueden ser algo optimistas.
3. **Los mismos estudiantes aparecen en varios años.** El resultado con estudiantes nuevos (0,592) es la mejor pista de lo que pasaría en otro colegio.
4. **Cuatro de cada diez casos no quedan en nivel alto.** Una ausencia de alerta no significa que el estudiante esté bien.

## Umbrales

Alto desde 0,3307 y medio desde 0,0742, elegidos con 2025: el alto busca el mejor F1 y la suma de alto y medio se limita al 20 % de las evaluaciones, lo que un tutor puede revisar.

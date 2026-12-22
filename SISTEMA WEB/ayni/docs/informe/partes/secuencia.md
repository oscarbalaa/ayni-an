La operación elegida cruza todos los servicios: un docente registra una llamada a Dirección y el administrador recalcula el riesgo.

![Diagrama de secuencia: de la llamada a Dirección a la alerta con factores](diagramas/secuencia-riesgo.png)

1. El docente registra la llamada. El académico valida que el estudiante sea suyo y la guarda.
2. El administrador pide recalcular. El académico confirma sesión, rol, colegio y plan.
3. El académico calcula las catorce señales de cada estudiante con una sola serie de consultas y las envía al servicio de IA, por lotes.
4. La IA devuelve probabilidad, nivel y factores.
5. El académico guarda el resultado y crea o actualiza las alertas dentro de una transacción.
6. El tutor ve la alerta con sus factores, registra una intervención y la cierra.

Si el paso 4 falla, el paso 5 continúa con el motor de reglas.

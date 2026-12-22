## Flujo completo de una operación real

La operación elegida atraviesa todos los componentes: un docente registra una llamada a Dirección y el administrador recalcula el riesgo. La @f:secuencia representa el intercambio de mensajes desde la interfaz hasta la persistencia.

![Diagrama de secuencia: de la llamada a Dirección a la alerta con factores](diagramas/secuencia-riesgo.png){secuencia ancho=15.9}

El flujo se desarrolla en seis pasos:

1. El docente registra la llamada. El servicio académico comprueba que el estudiante sea suyo y la guarda.
2. El administrador pide recalcular. El académico confirma la sesión, el rol, el colegio y el plan.
3. El académico calcula las catorce señales de cada estudiante con un grupo fijo de consultas, sin repetirlas por estudiante, y las envía al servicio de IA en bloques de hasta mil.
4. El servicio de IA devuelve la probabilidad, el nivel y los factores.
5. El académico guarda el resultado y crea o actualiza las alertas dentro de una sola transacción.
6. El tutor consulta la alerta, registra una intervención y la cierra.

Si el cuarto paso falla, el quinto continúa con el motor de reglas. La llamada y su respaldo están en el mismo método, de modo que ningún camino deja al colegio sin evaluación:

```
// backend/app/Servicios/Riesgo/MotorIa.php
try {
    foreach ($senales->chunk(1000) as $bloque) {
        $r = Servicio::http('ia', 20)->post('/v1/predicciones', [...])
            ->throw()->json();
        ...
    }
    return ['modelo' => $modelo, 'resultados' => $resultados];
} catch (Throwable $e) {
    Log::warning('La IA no respondió: se usan las reglas',
        ['error' => class_basename($e)]);
    return null;   // el llamador continúa con MotorReglas
}
```

## Prueba de carga

### Procedimiento

El guion `scripts/pruebas/carga.py` mide cinco operaciones de lectura con 1, 5, 10 y 20 usuarios simultáneos, durante 4 segundos cada una. En total se realizaron 41 185 peticiones, sin errores. La medición puede repetirse con una sola orden:

```
python scripts/pruebas/carga.py http://localhost:5173
```

**Condiciones.** Las dos versiones se midieron por separado, el 22 de diciembre de 2026, en la misma laptop de 8 hilos, con el cliente en el mismo equipo y otros programas abiertos. El límite de peticiones por minuto se elevó solo para la medición. **No son medidas de Google Cloud ni del VPS**, y tampoco sirven para decidir cuál versión es más rápida, porque también cambia la cantidad de datos.

### Resultados

La @t:carga-web contiene los resultados de la versión web, con 148 estudiantes, y la @t:carga-cloud, los de la versión Cloud, con 535 estudiantes y tres años de historia. El percentil 50 (p50) es el tiempo que no superó la mitad de las peticiones; el percentil 95 (p95), el que no superó el 95 %.

Tabla (carga-web): Prueba de carga de la versión web
Anchos: 2.7,1.1,1.1,0.9,1.2,1,1
| Operación | Usuarios a la vez | Peticiones | Errores | Por segundo | p50 (ms) | p95 (ms) |
| --- | --- | --- | --- | --- | --- | --- |
| Portada (React) | 1 | 1 681 | 0 | 419,9 | 2 | 3 |
| Portada (React) | 10 | 4 390 | 0 | 1 093,6 | 7 | 24 |
| Portada (React) | 20 | 3 956 | 0 | 984,9 | 14 | 45 |
| Estado del servicio y la base | 1 | 93 | 0 | 23,2 | 37 | 76 |
| Estado del servicio y la base | 10 | 559 | 0 | 138,3 | 69 | 106 |
| Estado del servicio y la base | 20 | 393 | 0 | 95,2 | 177 | 448 |
| Inicio del administrador | 1 | 27 | 0 | 6,7 | 128 | 256 |
| Inicio del administrador | 10 | 73 | 0 | 17,1 | 560 | 893 |
| Inicio del administrador | 20 | 135 | 0 | 30,0 | 617 | 1 060 |
| Lista de estudiantes | 1 | 56 | 0 | 13,8 | 62 | 134 |
| Lista de estudiantes | 10 | 185 | 0 | 45,0 | 201 | 386 |
| Lista de estudiantes | 20 | 262 | 0 | 61,3 | 292 | 519 |
| Alertas con factores | 1 | 34 | 0 | 8,3 | 101 | 197 |
| Alertas con factores | 10 | 91 | 0 | 20,2 | 461 | 744 |
| Alertas con factores | 20 | 56 | 0 | 10,0 | 1 816 | 2 801 |
Nota: Elaboración propia. Se omiten las filas de 5 usuarios, que están en `reportes/carga`.

Tabla (carga-cloud): Prueba de carga de la versión Cloud en local
Anchos: 2.7,1.1,1.1,0.9,1.2,1,1
| Operación | Usuarios a la vez | Peticiones | Errores | Por segundo | p50 (ms) | p95 (ms) |
| --- | --- | --- | --- | --- | --- | --- |
| Portada (React) | 1 | 1 908 | 0 | 476,7 | 2 | 3 |
| Portada (React) | 10 | 6 251 | 0 | 1 557,6 | 6 | 13 |
| Portada (React) | 20 | 7 225 | 0 | 1 799,2 | 9 | 19 |
| Estado del servicio y la base | 1 | 121 | 0 | 30,0 | 28 | 56 |
| Estado del servicio y la base | 10 | 530 | 0 | 130,3 | 71 | 115 |
| Estado del servicio y la base | 20 | 450 | 0 | 110,3 | 152 | 374 |
| Inicio del administrador | 1 | 20 | 0 | 4,9 | 202 | 248 |
| Inicio del administrador | 10 | 53 | 0 | 12,3 | 667 | 1 603 |
| Inicio del administrador | 20 | 57 | 0 | 12,0 | 1 518 | 2 273 |
| Lista de estudiantes | 1 | 69 | 0 | 17,1 | 53 | 98 |
| Lista de estudiantes | 10 | 244 | 0 | 58,9 | 155 | 290 |
| Lista de estudiantes | 20 | 264 | 0 | 63,4 | 286 | 565 |
| Alertas con factores | 1 | 33 | 0 | 8,1 | 115 | 169 |
| Alertas con factores | 10 | 143 | 0 | 33,1 | 280 | 450 |
| Alertas con factores | 20 | 94 | 0 | 21,8 | 827 | 1 554 |
Nota: Elaboración propia. Se omiten las filas de 5 usuarios, que están en `reportes/carga`.

### Análisis

Con un usuario, todas las operaciones respondieron por debajo de 300 ms en el percentil 95. Con veinte simultáneos, la más lenta fue el inicio del administrador, que reúne varios indicadores y llegó a 2,3 segundos en la versión con más datos. Es una pantalla que abren pocas personas, pero marca el primer punto que habría que optimizar si el colegio creciera.

La prueba también sirvió para corregir. Con los datos del colegio completo, el inicio del administrador tardaba 1 591 ms (p50, un usuario), porque para saber qué docente debía registrar asistencia se calculaba el resumen del bimestre, que esa pantalla no usa. Al separar ambos cálculos y ajustar PostgreSQL a discos de estado sólido, bajó a 202 ms.

La disponibilidad observada durante las pruebas fue del 100 % de las peticiones, lo que solo describe esos minutos. Una cifra de disponibilidad con sentido exige semanas de medición sobre el sistema publicado, y queda pendiente junto con la repetición de esta prueba contra las direcciones públicas.

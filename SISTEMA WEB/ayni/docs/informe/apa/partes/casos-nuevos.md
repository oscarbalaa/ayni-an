## Requisitos incorporados

El análisis de la Unidad I definió 68 requisitos funcionales. Las unidades II y III agregaron catorce, que la @t:rf-nuevos presenta con su actor y su prioridad.

Tabla (rf-nuevos): Requisitos funcionales incorporados
Anchos: 0.8,4.6,1.8,0.9
| Código | Requisito | Actor | Prioridad |
|---|---|---|---|
| RF-69 | Registrar llamadas a Dirección con motivo, acuerdo y cita al apoderado, y consultar cuántas tuvo cada estudiante en el año | Docente y administrador | Alta |
| RF-70 | Estimar el riesgo de cada estudiante con un modelo que use asistencia, notas, conducta y llamadas a Dirección | Sistema | Alta |
| RF-71 | Explicar cada predicción con los factores que suben y bajan el riesgo, y guardarla con la versión del modelo | Sistema | Alta |
| RF-72 | Calcular el riesgo con el motor de reglas si la IA no está disponible | Sistema | Alta |
| RF-73 | Enviar a la IA solo indicadores numéricos y rechazar cualquier dato personal | Sistema | Alta |
| RF-74 | Configurar nombre, logo, contacto, misión e idioma del colegio y mostrarlos en la portada, el ingreso y el menú | Administrador | Alta |
| RF-75 | Atender varios colegios con datos separados: ninguno ve ni cambia lo de otro | Sistema | Alta |
| RF-76 | Mostrar los planes solo en la versión Cloud | Público | Alta |
| RF-77 | Abrir una cuenta de exploración gratis con un enlace personal de un solo uso | Público | Alta |
| RF-78 | Contratar, renovar o mejorar un plan con un pago simulado que no pide datos de tarjeta | Público y administrador | Alta |
| RF-79 | Aplicar los límites del plan: estudiantes, aulas, espacio y predicciones | Sistema | Alta |
| RF-80 | Al vencer el plan, permitir consultar y exportar durante 40 días, avisar y luego eliminar el espacio | Sistema | Media |
| RF-81 | Guardar logos, materiales y entregas en un servicio de archivos, con objetos en la nube | Sistema | Alta |
| RF-82 | Identificar cada petición con una traza y publicar el estado y las métricas de cada servicio | Sistema | Alta |

## Casos de uso incorporados

Se especifican los tres casos de uso que concentran el trabajo de estas unidades. El primero (@t:cu-llamada) produce el dato nuevo que utiliza la inteligencia artificial; el segundo (@t:cu-riesgo) la ejecuta; el tercero (@t:cu-plan) representa el ingreso de un colegio a la versión Cloud.

Tabla (cu-llamada): Especificación del caso de uso Registrar una llamada a Dirección
Anchos: 1.5,6
| Elemento | Descripción |
|---|---|
| Actor | Docente, coordinador o administrador |
| Precondición | Sesión iniciada; el estudiante tiene matrícula activa y, si el actor es docente, pertenece a su ámbito |
| Flujo principal | 1. El actor abre *Llamadas a Dirección* y elige al estudiante. 2. Escribe la fecha, el motivo y el acuerdo. 3. Indica si se citó al apoderado. 4. Guarda. 5. El sistema actualiza el número de llamadas del estudiante en el año |
| Flujos alternativos | Motivo de menos de 10 caracteres o fecha futura: el error aparece junto al campo. Estudiante ajeno al docente: 403 |
| Postcondición | La llamada queda registrada con su autor y se considera en el siguiente cálculo del riesgo |
| Requisitos | RF-69 |

Tabla (cu-riesgo): Especificación del caso de uso Calcular el riesgo con inteligencia artificial
Anchos: 1.5,6
| Elemento | Descripción |
|---|---|
| Actor | Sistema, o administrador con el botón *Recalcular* |
| Precondición | Hay un bimestre en curso con clases registradas |
| Flujo principal | 1. El sistema reúne las catorce señales de cada estudiante. 2. Las envía sin datos personales al servicio de IA. 3. Recibe probabilidad, nivel y factores. 4. Guarda la predicción con la versión del modelo. 5. Crea o actualiza la alerta del tutor |
| Flujos alternativos | La IA no responde: se usa el motor de reglas. El plan no tiene predicciones disponibles: se informa y se conserva el último resultado o se usan las reglas |
| Postcondición | Cada estudiante tiene un nivel de riesgo vigente y explicado |
| Requisitos | RF-70, RF-71, RF-72 y RF-73 |

Tabla (cu-plan): Especificación del caso de uso Contratar un plan
Anchos: 1.5,6
| Elemento | Descripción |
|---|---|
| Actor | Representante de un colegio |
| Precondición | La aplicación se ejecuta en la versión Cloud |
| Flujo principal | 1. El representante compara los planes. 2. Escribe los datos del colegio y del administrador. 3. Completa el pago simulado. 4. Recibe por correo un enlace personal. 5. Abre el enlace y crea su contraseña. 6. El sistema crea el espacio del colegio |
| Flujos alternativos | Pago rechazado: el pedido queda sin activar y puede intentarse otra vez. Enlace vencido: se solicita uno nuevo. Enlace ya usado: 409 |
| Postcondición | El colegio tiene un esquema propio, vacío y separado de los demás |
| Requisitos | RF-75, RF-76, RF-77 y RF-78 |

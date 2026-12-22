## Requerimientos comprometidos y estado

El grupo comprometió 82 requisitos funcionales: 68 en la Unidad I y 14 en las unidades siguientes. Todos están implementados y cada uno tiene pruebas automáticas que lo verifican. La @t:trazabilidad los presenta con su estado y su evidencia, que es el número de casos y el nombre de los archivos de prueba. El detalle caso por caso está en `docs/trazabilidad.md` y en `casos_prueba.xlsx`.

La relación se comprueba de forma automática: si un requisito quedara sin pruebas, la integración continua fallaría.

Tabla (trazabilidad): Requerimientos, estado y evidencia
Anchos: 0.85,4.3,1.3,2.6
| Código | Requisito | Estado | Evidencia |
| --- | --- | --- | --- |
| RF-01 | Mostrar la landing con las secciones "Descubre Ayni", "¿Qué es Ayni?", "Piki y Tambo" y "Contacto" (datos de contacto, sin formulario) | Implementado | 17 pruebas: m3-diseno |
| RF-02 | Mostrar el selector "¿Cómo deseas ingresar?" con acceso de estudiante, de docente y el enlace "Administración" | Implementado | 17 pruebas: m3-diseno |
| RF-03 | Iniciar sesión con usuario (según D5), contraseña y captcha, en la pantalla propia de cada acceso | Implementado | 39 pruebas: IngresoTest, acceso, m4-acceso |
| RF-04 | Generar un captcha propio en imagen, con botón para cambiarlo; cada captcha sirve una sola vez y vence a los 5 minutos | Implementado | 25 pruebas: CaptchaTest, acceso, m4-acceso |
| RF-05 | Bloquear la cuenta tras 5 intentos fallidos. Estudiantes y docentes: hasta que el admin desbloquee. Administradores: 15 minutos. Avisar por correo si el usuario tiene uno | Implementado | 33 pruebas: IngresoTest, acceso, m4-acceso |
| RF-06 | Recuperar la contraseña con un enlace enviado al correo registrado, de un solo uso y válido 30 minutos | Implementado | 21 pruebas: RecuperacionTest, validaciones, acceso, m4-acceso |
| RF-07 | Obligar a cambiar la contraseña temporal en el primer ingreso | Implementado | 34 pruebas: IngresoTest, acceso, m4-acceso |
| RF-08 | Cerrar sesión a pedido y cerrarla automáticamente tras 1 hora de inactividad | Implementado | 34 pruebas: IngresoTest, acceso, m4-acceso |
| RF-09 | Restringir cada pantalla y cada operación según el rol y el ámbito del usuario | Implementado | 42 pruebas: IngresoTest, RutasTest, UsuariosTest, acceso, m4-acceso |
| RF-10 | Registrar la fecha y hora del último acceso | Implementado | 32 pruebas: IngresoTest, m4-acceso |
| RF-11 | Listar usuarios con búsqueda, filtros por rol y estado, y paginación | Implementado | 43 pruebas: UsuariosTest, usuarios, m5-usuarios |
| RF-12 | Crear, editar, activar e inactivar usuarios | Implementado | 46 pruebas: UsuariosTest, usuarios, m5-usuarios |
| RF-13 | Desbloquear cuentas y generar contraseña temporal, enviándola por correo si el usuario tiene uno | Implementado | 44 pruebas: UsuariosTest, usuarios, m5-usuarios |
| RF-14 | Ver los datos de mi perfil y editar mi celular y correo | Implementado | 20 pruebas: PerfilTest, usuarios, m5-usuarios |
| RF-15 | Cambiar mi contraseña indicando la actual | Implementado | 24 pruebas: IngresoTest, PerfilTest, usuarios, m5-usuarios |
| RF-16 | Registrar quién y cuándo creó o modificó cada usuario | Implementado | 40 pruebas: UsuariosTest, m5-usuarios |
| RF-17 | Gestionar periodos académicos (planificado, en curso, cerrado) | Implementado | 28 pruebas: PeriodosTest, estructura, m6-estructura |
| RF-18 | Gestionar los bimestres de cada periodo con sus fechas y su **fecha de cierre de notas** | Implementado | 31 pruebas: PeriodosTest, estructura, m6-estructura |
| RF-19 | Gestionar grados de primaria y secundaria y sus secciones ("Única" o A, B, C…) | Implementado | 23 pruebas: AulasTest, estructura, m6-estructura |
| RF-20 | Gestionar aulas (grado + sección + periodo), con capacidad y tutor | Implementado | 23 pruebas: AulasTest, estructura, m6-estructura |
| RF-21 | Gestionar asignaturas (código, nombre, horas semanales, estado) | Implementado | 18 pruebas: CatalogosTest, estructura, m6-estructura |
| RF-22 | Gestionar los tipos de evaluación (Práctica, Proyecto, Examen, Semanal, Parcial…) | Implementado | 18 pruebas: CatalogosTest, estructura, m6-estructura |
| RF-23 | Asignar cada curso de un aula a un docente (carga académica) | Implementado | 18 pruebas: HorariosTest, estructura, m6-estructura |
| RF-24 | Designar coordinadores académicos y su ámbito | Implementado | 23 pruebas: AulasTest, estructura, m6-estructura |
| RF-25 | Gestionar el horario semanal de cada aula, impidiendo cruces de docente y de aula | Implementado | 18 pruebas: HorariosTest, estructura, m6-estructura |
| RF-26 | Configurar los datos del colegio: nombre, nota aprobatoria, umbrales de riesgo y equivalencias literales | Implementado | 18 pruebas: CatalogosTest, estructura, m6-estructura |
| RF-27 | Gestionar docentes, creando su usuario automáticamente | Implementado | 19 pruebas: DocentesTest, personas, m7-personas |
| RF-28 | Gestionar estudiantes, creando su usuario y su código automáticamente | Implementado | 20 pruebas: EstudiantesTest, personas, m7-personas |
| RF-29 | Gestionar los apoderados de cada estudiante, con uno solo como principal | Implementado | 20 pruebas: EstudiantesTest, personas, m7-personas |
| RF-30 | Importar estudiantes desde Excel: plantilla, vista previa, errores por fila, descarga de filas con error, e importar solo las válidas (opcionalmente matriculándolos y creando su usuario) | Implementado | 19 pruebas: ImportacionTest, personas, m7-personas |
| RF-31 | Matricular estudiantes en un aula del periodo | Implementado | 18 pruebas: MatriculasTest, personas, m7-personas |
| RF-32 | Retirar o anular una matrícula indicando el motivo | Implementado | 18 pruebas: MatriculasTest, personas, m7-personas |
| RF-33 | Registrar la asistencia de una clase (P/F/T/J), con todos presentes por defecto, observación por estudiante, y opción de guardar borrador o guardar definitivo | Implementado | 29 pruebas: AsistenciaTest, asistencia, m8-asistencia |
| RF-34 | Corregir la asistencia registrada hasta las 11:59 p. m. del mismo día | Implementado | 26 pruebas: AsistenciaTest, m8-asistencia |
| RF-35 | Corregir asistencias pasadas y justificar faltas, dejando registro de quién lo hizo | Implementado | 27 pruebas: AsistenciaTest, asistencia, m8-asistencia |
| RF-36 | Consultar mi asistencia: porcentaje, faltas y tardanzas por curso, y calendario | Implementado | 27 pruebas: AsistenciaTest, asistencia, m8-asistencia |
| RF-37 | Mostrar al docente un aviso cuando un estudiante acumula faltas en la semana | Implementado | 29 pruebas: AsistenciaTest, asistencia, m8-asistencia |
| RF-38 | Crear y editar evaluaciones: título, tipo, fecha de asignación, fecha límite, peso relativo, **puntaje máximo** (por ejemplo, un examen sobre 50) e indicaciones; dejarlas en **borrador** (solo las ve el docente) o **publicadas** | Implementado | 25 pruebas: BorradorYPuntajeTest, EvaluacionesTest, evaluaciones, m9-evaluaciones |
| RF-39 | Adjuntar material de apoyo a una evaluación | Implementado | 14 pruebas: EvaluacionesTest, m9-evaluaciones |
| RF-40 | Consultar mis actividades (pendientes y entregadas) y su detalle, con el peso en % del bimestre | Implementado | 16 pruebas: EntregasTest, evaluaciones, m9-evaluaciones |
| RF-41 | Subir mi entrega (PDF), guardar borrador, entregar y ver el historial de la actividad | Implementado | 16 pruebas: EntregasTest, evaluaciones, m9-evaluaciones |
| RF-42 | Calcular el estado de entrega (entregado, tardío, no entregado) según la fecha límite, permitiendo que el docente lo corrija | Implementado | 26 pruebas: CalificacionesTest, EntregasTest, m9-evaluaciones |
| RF-43 | Registrar notas de 0 al puntaje máximo de la evaluación (20 por defecto), con aviso de cambios sin guardar, y exportarlas a Excel | Implementado | 21 pruebas: CalificacionesTest, evaluaciones, m9-evaluaciones |
| RF-44 | Calcular el promedio ponderado de cada bimestre por curso | Implementado | 19 pruebas: CalificacionesTest, evaluaciones, m9-evaluaciones |
| RF-45 | Publicar los promedios del curso, mostrando antes a quiénes se les asignará 0 por evaluaciones sin nota | Implementado | 19 pruebas: CalificacionesTest, evaluaciones, m9-evaluaciones |
| RF-46 | Cerrar un bimestre manualmente, y cerrarlo automáticamente al llegar su fecha de cierre | Implementado | 18 pruebas: CalificacionesTest, m9-evaluaciones |
| RF-47 | Consultar mis notas publicadas por curso y su detalle, con la equivalencia literal | Implementado | 20 pruebas: CalificacionesTest, evaluaciones, m9-evaluaciones |
| RF-48 | Consultar mi horario semanal | Implementado | 20 pruebas: CalificacionesTest, evaluaciones, m9-evaluaciones |
| RF-49 | Registrar incidencias de un estudiante: tipo, gravedad, fecha y descripción | Implementado | 19 pruebas: IncidenciasTest, seguimiento, m10-seguimiento |
| RF-50 | Consultar y filtrar el historial de incidencias | Implementado | 19 pruebas: IncidenciasTest, seguimiento, m10-seguimiento |
| RF-51 | Notificar dentro del sistema (campana) los siguientes eventos, con contador y marca de leída: nota publicada, falta registrada, actividad por vencer, alerta asignada y cierre de bimestre próximo | Implementado | 14 pruebas: NotificacionesTest, seguimiento, m10-seguimiento |
| RF-52 | Calcular el nivel de riesgo (BAJO, MEDIO, ALTO) de cada estudiante con reglas, guardando qué reglas se activaron | Implementado | 26 pruebas: RiesgoTest, MotorReglasTest, m11-alertas |
| RF-53 | Generar recomendaciones de intervención según las reglas activadas | Implementado | 26 pruebas: RiesgoTest, MotorReglasTest, m11-alertas |
| RF-54 | Crear alertas para los estudiantes en riesgo MEDIO o ALTO y asignarlas a un responsable | Implementado | 26 pruebas: RiesgoTest, riesgo, m11-alertas |
| RF-55 | Gestionar la alerta: cambiar su estado con justificación, registrar intervenciones y ver su historial | Implementado | 22 pruebas: AlertasTest, riesgo, m11-alertas |
| RF-56 | Generar alertas administrativas: usuarios bloqueados, estudiantes sin matrícula, docentes sin registrar asistencia, cursos o aulas sin docente o tutor, y bimestre por cerrar con notas pendientes | Implementado | 13 pruebas: AlertasAdministrativasTest, m11-alertas |
| RF-57 | Mostrar el panel de riesgo del colegio | Implementado | 16 pruebas: PanelesTest, riesgo, m11-alertas |
| RF-58 | Mostrar el panel de coordinación de su ámbito | Implementado | 12 pruebas: PanelesTest, m11-alertas |
| RF-59 | Mostrar el inicio de cada rol con indicadores, pendientes, horario del día y fecha de cierre del bimestre | Implementado | 19 pruebas: InicioTest, inicio, m12-inicio |
| RF-60 | Mostrar la ficha 360° del estudiante: datos, notas, asistencia, entregas, incidencias, alertas y apoderados | Implementado | 15 pruebas: FichaTest, inicio, m12-inicio |
| RF-61 | Listar mis estudiantes con sus indicadores, por curso o, si es tutor, de toda su aula; con el motivo de su nivel de riesgo | Implementado | 15 pruebas: FichaTest, inicio, m12-inicio |
| RF-62 | Generar la boleta de notas en PDF | Implementado | 11 pruebas: ReportesTest, m12-inicio |
| RF-63 | Exportar la asistencia por aula a Excel | Implementado | 12 pruebas: ReportesTest, inicio, m12-inicio |
| RF-64 | Exportar el consolidado de notas por bimestre | Implementado | 12 pruebas: ReportesTest, inicio, m12-inicio |
| RF-65 | Instalar, verificar, encender, pausar y reiniciar el sistema local desde un panel con menú (`AYNI.bat` en Windows, `AYNI.sh` en Linux) | Implementado | 14 pruebas: SaludTest, m1-esqueleto |
| RF-66 | Crear y restaurar respaldos de la base de datos desde el panel | Implementado | 3 pruebas: respaldo.test |
| RF-67 | Cargar datos de demostración con fechas relativas al día de instalación | Implementado | 30 pruebas: DatosDemostracionTest |
| RF-68 | Mostrar en local los correos que el sistema enviaría (bandeja de prueba) | Implementado | 1 pruebas: m4-acceso |
| RF-69 | Registrar llamadas a Dirección con motivo, acuerdo y cita al apoderado, y consultar cuántas tuvo cada estudiante en el año | Implementado | 23 pruebas: LlamadasTest, nube, m15-colegio |
| RF-70 | Estimar el riesgo de cada estudiante con un modelo de IA que use asistencia, notas, conducta y llamadas a Dirección | Implementado | 13 pruebas: MotorIaTest, test_ia, m15-colegio |
| RF-71 | Explicar cada predicción con los factores que suben y bajan el riesgo, y guardarla con la versión del modelo | Implementado | 9 pruebas: MotorIaTest, test_ia |
| RF-72 | Calcular el riesgo con el motor de reglas si la IA no está disponible | Implementado | 9 pruebas: MotorIaTest, test_ia |
| RF-73 | Enviar a la IA solo indicadores numéricos y rechazar cualquier dato personal | Implementado | 9 pruebas: MotorIaTest, test_ia |
| RF-74 | Configurar nombre, logo, contacto, misión e idioma del colegio y mostrarlos en la portada, el ingreso y el menú | Implementado | 27 pruebas: PortalTest, nube, m15-colegio |
| RF-75 | Atender varios colegios con datos separados: ninguno ve ni cambia lo de otro | Implementado | 8 pruebas: ColegiosTest |
| RF-76 | Mostrar los planes solo en la versión Cloud; la versión web no los tiene | Implementado | 34 pruebas: PortalTest, nube, test_suscripciones, m15-colegio |
| RF-77 | Abrir una cuenta de exploración gratis con un enlace personal de un solo uso | Implementado | 23 pruebas: nube, test_suscripciones |
| RF-78 | Contratar, renovar o mejorar un plan con un pago simulado que no pide datos de tarjeta | Implementado | 23 pruebas: nube, test_suscripciones |
| RF-79 | Aplicar los límites del plan: estudiantes, aulas, espacio y predicciones | Implementado | 31 pruebas: ColegiosTest, nube, test_suscripciones |
| RF-80 | Al vencer el plan, permitir consultar y exportar durante 40 días, avisar y luego eliminar el espacio | Implementado | 31 pruebas: ColegiosTest, nube, test_suscripciones |
| RF-81 | Guardar logos, materiales y entregas en un servicio de archivos, con objetos en la nube | Implementado | 11 pruebas: PortalTest, test_archivos |
| RF-82 | Identificar cada petición con una traza y publicar el estado y las métricas de cada servicio | Implementado | 23 pruebas: PortalTest, test_archivos, test_ia, test_suscripciones |
Nota: Elaboración propia, a partir de `docs/trazabilidad.md`. Un mismo caso puede verificar más de un requisito.

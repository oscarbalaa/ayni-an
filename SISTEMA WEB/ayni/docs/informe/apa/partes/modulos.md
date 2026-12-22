## Módulos por perfil

La aplicación final reúne los módulos de la Unidad I y los que se agregaron después. La @t:modulos indica qué puede hacer cada perfil en cada uno.

Tabla (modulos): Funciones de cada módulo según el perfil
Anchos: 1.6,2.3,2.3,1.8
| Módulo | Administrador | Docente y coordinador | Estudiante |
|---|---|---|---|
| Usuarios y acceso | Crea cuentas y las desbloquea | Cambia su contraseña | Cambia su contraseña |
| Estructura académica | Periodos, bimestres, aulas, cursos y horarios | Consulta su horario | Consulta su horario |
| Personas y matrículas | Registra, importa de Excel, matricula y traslada | Consulta a sus estudiantes | Ve su perfil |
| Asistencia | Corrige con justificación | Registra por clase | Ve la suya |
| Evaluaciones y notas | Cierra bimestres | Crea evaluaciones, califica y publica | Entrega archivos y ve sus notas |
| Incidencias y llamadas a Dirección | Registra y consulta todas | Registra y consulta las de sus estudiantes | Recibe un aviso de la incidencia |
| Alertas y riesgo con IA | Panel de todo el colegio | Atiende sus alertas; el coordinador ve su ámbito | No las ve |
| Reportes | Boletas en PDF, asistencia y consolidado en Excel | Asistencia de sus aulas | Su boleta |
| Configuración institucional | Nombre, logo, contacto, misión e idioma | — | — |
| Planes y suscripción (solo Cloud) | Contrata, renueva y exporta los datos | — | — |

El estudiante no ve su nivel de riesgo. Fue una decisión de diseño: una etiqueta de riesgo sin acompañamiento puede desalentar, y la función de la alerta es que un adulto se acerque a conversar.

## Proceso principal: de la asistencia a la intervención

### Registrar la asistencia

El docente abre *Asistencia*, elige el curso y marca a cada estudiante como presente, con tardanza, ausente o justificado (@f:m-asistencia). Puede guardar un borrador o registrar la clase como definitiva. Al hacerlo, el riesgo de esa aula se vuelve a calcular.

![Registro de asistencia de una clase](../manual/capturas/pc/31-docente-asistencia.png){m-asistencia}
Nota: Captura del sistema implementado, con datos ficticios.

### Registrar notas

Cada evaluación conserva su propio puntaje máximo y AYNI lo convierte a la escala de 20. La @f:m-notas muestra el registro de una evaluación, donde cada campo rechaza valores fuera de rango mientras se escribe.

![Registro de notas de una evaluación](../manual/capturas/pc/36-docente-notas.png){m-notas}
Nota: Captura del sistema implementado, con datos ficticios.

### Detectar y atender el riesgo

El panel de riesgo (@f:m-riesgo) ofrece al administrador una vista del colegio: cuántos estudiantes hay en cada nivel, qué aulas concentran los casos y qué factores aparecen con más frecuencia. Desde ahí se llega al detalle de cada alerta.

![Panel de riesgo académico del colegio](../manual/capturas/pc/48-admin-panel-riesgo.png){m-riesgo alto=0.85}
Nota: Captura del sistema implementado, con datos sintéticos.

El tutor abre la alerta, lee los factores que la explican, conversa con el estudiante o con su familia, registra la intervención y cierra la alerta con una justificación (@f:detalle-alerta). La ficha 360° reúne en una sola pantalla todo lo que el colegio sabe del estudiante (@f:m-ficha).

![Ficha 360° del estudiante](../manual/capturas/pc/58-docente-ficha-360.png){m-ficha alto=0.8}
Nota: Captura del sistema implementado, con datos ficticios.

## Configuración del colegio

El nombre, el logo, los datos de contacto, la misión y el idioma dejaron de estar en el código. El administrador los edita desde la pantalla de la @f:m-config y el cambio aparece en la portada, en el ingreso y en el menú. Esta función, que parece menor, es la que permite que AYNI sirva a cualquier colegio sin tocar el programa.

![Configuración institucional](../manual/capturas/pc/55-admin-configuracion.png){m-config}
Nota: Captura del sistema implementado, con datos ficticios.

## Planes de la versión Cloud

La versión Cloud se ofrece con cuatro planes, definidos según el tamaño del colegio (@t:planes). Los límites se aplican en el servidor: al llegar al máximo, el sistema lo informa y no pierde ningún dato.

Tabla (planes): Planes de la versión Cloud
Anchos: 1.6,1.1,1.2,1.1,1.3,2.8
| Plan | Precio mensual (S/) | Estudiantes | Espacio (GB) | Predicciones al mes | Acompañamiento |
|---|---|---|---|---|---|
| Exploración gratis | 0 | 40, en un aula | 0,5 | 40 | Ayuda en línea |
| Esencial | 199 | 120 | 5 | 600 | Autocarga guiada y soporte por correo |
| Académico | 449 | 600 | 20 | 3 000 | Importación inicial y capacitación grupal |
| Institucional | 899 | 1 200 | 60 | 6 000 | Incorporación programada y soporte prioritario |
Nota: Elaboración propia. Los precios son una propuesta comercial del grupo y no se han validado con clientes.

![Página de planes de la versión Cloud](../manual/capturas/pc/60-cloud-planes.png){m-planes alto=0.9}
Nota: Captura del sistema implementado.

El pago es una simulación, y la pantalla lo advierte: no pide ni guarda datos de tarjetas. La compra (@f:m-planes y @f:m-pago) termina con un enlace personal de un solo uso que llega por correo y con el que el representante crea su contraseña. Cuando un plan vence, el espacio queda en modo de consulta durante 40 días, con avisos previos al borrado, y el administrador puede exportar toda su información.

![Pago simulado de un plan](../manual/capturas/pc/64-cloud-pago.png){m-pago}
Nota: Captura del sistema implementado. No se procesan pagos reales.

El uso completo, pantalla por pantalla, está en el Manual de usuario que acompaña a esta entrega.

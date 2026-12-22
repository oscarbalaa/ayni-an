# Resumen

Este informe presenta el segundo avance de AYNI, la plataforma web de gestión académica y seguimiento del estudiante desarrollada para la Institución Educativa Privada El Señor es mi Pastor, de Nuevo Chimbote. En la primera unidad AYNI era una sola aplicación Laravel con MySQL que calculaba el riesgo académico con reglas fijas. En esta unidad se conservó el producto completo y se amplió con una arquitectura distribuida de cuatro servicios en contenedores: el académico, que sigue siendo el punto de entrada, y los de inteligencia artificial, archivos y suscripciones. La base de datos pasó a PostgreSQL 18. El motor de reglas dio paso a un modelo de árboles potenciados que combina asistencia, notas, conducta y llamadas a Dirección, explica cada resultado con sus factores y tiene a las reglas como respaldo cuando no responde. La API académica documenta 163 operaciones en OpenAPI. La última corrida de pruebas terminó con 1 089 casos aprobados, ninguno fallido y 31 omitidos. Los manifiestos de Kubernetes se comprobaron en un clúster local, donde se verificaron el escalado manual, la recuperación de un pod y la reversión de una versión. La publicación en Google Cloud y AWS está automatizada, pero sigue pendiente de las cuentas del grupo, y así se declara. El informe incluye el protocolo del experimento que se ejecuta en la Unidad III.

*Palabras clave:* microservicios, contenedores, Docker, Kubernetes, API REST, inteligencia artificial explicable, riesgo académico

# Introducción

La primera versión de AYNI resolvió un problema concreto: reunir en un solo sistema la asistencia, las evaluaciones y el seguimiento que el colegio llevaba en hojas de cálculo, archivos PDF y una aplicación de asistencia separada. También dejó dos asuntos abiertos. El primero era técnico: toda la aplicación vivía en un solo proceso, guardaba los archivos en su propio disco y solo podía crecer comprando un servidor más grande. El segundo era funcional: el riesgo de cada estudiante se calculaba con umbrales fijos, incapaces de combinar varias señales débiles.

Esta unidad atiende ambos asuntos sin empezar un sistema nuevo. La aplicación de la semana 6 sigue funcionando completa, con sus pantallas, sus perfiles y sus pruebas. Sobre ella se separaron las responsabilidades que tenían un motivo para vivir aparte y se incorporó un componente de inteligencia artificial integrado en el flujo de alertas que ya usaban los tutores.

El trabajo siguió el mismo método de la unidad anterior: incrementos pequeños, cada uno con sus pruebas. Se mantuvo también una regla que condiciona la lectura de este documento: solo se informa como realizado lo que se ejecutó. Por esa razón, la publicación en las nubes comerciales aparece como pendiente, aunque los guiones que la automatizan estén escritos.

El informe se organiza en doce capítulos que siguen las secciones exigidas por la guía del curso. El Capítulo I resume la evolución del producto. El Capítulo II reúne los conceptos que sustentan las decisiones. Los Capítulos III a VI describen la arquitectura, los servicios, la API y los contenedores. El Capítulo VII explica la integración de la inteligencia artificial y el flujo completo de una operación. Los Capítulos VIII a X tratan las pruebas, el despliegue con Kubernetes y la seguridad. El Capítulo XI presenta la investigación en desarrollo y el Capítulo XII, el plan hasta la semana 16.

# Capítulo: Resumen de evolución

## Punto de partida

Al cierre de la Unidad I, AYNI era un sistema académico publicado con HTTPS, con 42 tablas en MySQL, cuatro perfiles de usuario y 667 pruebas automáticas. Su arquitectura en capas y su API sin estado facilitaron esta segunda etapa: la configuración ya se leía de variables de entorno, los archivos pasaban por una abstracción de disco y las tablas de predicción guardaban los factores y el modelo de origen, a la espera de un modelo que reemplazara a las reglas.

## Qué se conservó, qué se corrigió y qué se incorporó

La @t:evolucion resume los cambios desde el primer avance.

Tabla (evolucion): Evolución de AYNI desde la Unidad I
Anchos: 1,1,1
| Se conservó | Se corrigió | Se incorporó |
|---|---|---|
| Todos los módulos y los perfiles de administrador, coordinador, docente y estudiante | La base de datos pasó de MySQL a PostgreSQL 18 | Microservicios de inteligencia artificial, archivos y suscripciones |
| El flujo central: matrícula, asistencia, notas, alerta e intervención | El nombre, el logo y el contacto del colegio dejaron de estar en el código | Predicción de riesgo con factores explicados |
| El motor de reglas, ahora como respaldo de la IA y como línea base del experimento | Los archivos salieron del disco de la aplicación | Registro de llamadas a Dirección y de citas al apoderado |
| Las pruebas automáticas, que se ampliaron | Las consultas que dependían de funciones propias de MySQL | Versión Cloud con varios colegios, planes y pago simulado |
| El panel de instalación local | Los registros ahora son JSON y llevan una traza | Portada, menú e ingreso en español e inglés, y en quechua como versión preliminar |

Los textos en quechua los preparó el equipo y todavía no los revisó un hablante nativo. La aplicación lo advierte al elegir ese idioma.

La @t:cifras permite dimensionar el crecimiento del producto.

Tabla (cifras): El producto en cifras
Anchos: 3,1.4,1.4
| Indicador | Unidad I | Unidad II |
|---|---|---|
| Servicios que se despliegan por separado | 1 | 4 |
| Tablas del esquema académico | 42 | 44 |
| Operaciones de la API académica | 126 | 163 |
| Requisitos funcionales | 68 | 82 |
| Pruebas automáticas aprobadas | 667 | 1 089 |
Nota: Elaboración propia. Las cifras de la Unidad I provienen de su informe. Los 82 requisitos incluyen los de la versión Cloud.

## Interfaz

Las pantallas conservan el diseño aprobado en la primera unidad y suman las nuevas. La @f:inicio-docente muestra el inicio del docente, que reúne sus tareas pendientes, sus clases del día y el estado de los estudiantes que coordina.

![Inicio del docente](../manual/capturas/pc/55-docente-inicio.png){inicio-docente alto=0.85}
Nota: Captura del sistema implementado, con datos ficticios.

{{casos-nuevos}}

# Capítulo: Marco conceptual

{{fundamentos}}

# Capítulo: Arquitectura distribuida

{{arquitectura}}

# Capítulo: Diseño de microservicios

{{microservicios}}

# Capítulo: Contrato de la API

{{api}}

# Capítulo: Contenedores y registro de imágenes

{{contenedores}}

# Capítulo: Integración de la inteligencia artificial

{{ia}}

{{flujo}}

# Capítulo: Pruebas de integración

{{pruebas}}

## Prueba con un servicio caído

El 22 de diciembre de 2026 se detuvo a propósito el servicio de inteligencia artificial mientras la versión Cloud estaba en ejecución. A los quince segundos, el recálculo del riesgo respondió con el código 200 y dejó en el registro el aviso «La IA no respondió: se usan las reglas». La alerta automática llegó por correo un minuto y 41 segundos después de la caída (@f:correo-alerta). Al encender de nuevo el servicio, el sistema volvió a usarlo sin intervención manual.

![Correo de alerta recibido durante la caída del servicio de IA](evidencias/alerta-correo.png){correo-alerta ancho=13}
Nota: Captura de la bandeja de correos de prueba del entorno local.

# Capítulo: Despliegue en la nube y Kubernetes

{{despliegue}}

{{kubernetes}}

# Capítulo: Seguridad y configuración

{{seguridad}}

# Capítulo: Investigación en desarrollo

{{investigacion}}

## Lo que se ejecuta en la Unidad III

En la tercera unidad se aplica este protocolo sin modificarlo, se informan los resultados de 2026 con sus intervalos y se redacta el artículo. Los resultados del modelo y las mediciones de la nube se presentan por separado, porque responden a preguntas distintas: uno puede acertar mucho y tardar demasiado, o al revés.

# Capítulo: Plan actualizado

## Tareas, responsables y riesgos

La @t:plan detalla lo que falta para la entrega de la semana 16.

Tabla (plan): Tareas pendientes para la semana 16
Anchos: 2.6,1.2,1.7,2.6
| Tarea | Responsable | Riesgo | Medida |
|---|---|---|---|
| Publicar en Google Cloud y AWS; adquirir y preparar el VPS | Oscar Balarezo | Cuentas sin facturación activa | Activarlas con anticipación; la ejecución local queda como respaldo |
| Plan de migración y práctica de Kubernetes | Oscar Balarezo | Costo del clúster | Crearlo solo durante la práctica |
| Planes, precios, nicho e interfaces | Sofía Flores | Cambios de último minuto | Congelar la versión un día antes |
| Artículo y validación con el colegio | Jerson Ramírez | Demora en la firma | Solicitarla con un resumen de una página |
| Documentación de la API, pruebas y manual de usuario | Lucciano Camargo | Capturas desactualizadas | Se generan con las pruebas automáticas |
| Informe, diagramas y carpetas de entrega | José Núñez | Versiones distintas del informe | Una sola fuente en el repositorio |

## Cronograma de despliegue final

El despliegue sigue el orden de la @t:cronograma. Cada paso tiene una comprobación, y no se avanza al siguiente si la comprobación falla.

Tabla (cronograma): Orden del despliegue final
Anchos: 0.6,3.4,3
| Paso | Actividad | Comprobación |
|---|---|---|
| 1 | Respaldar el sistema actual | El respaldo se restaura en una base vacía |
| 2 | Crear las cuentas y fijar una alerta de presupuesto | Se recibe el correo de confirmación |
| 3 | Publicar el servicio de archivos en AWS | `GET /salud` responde 200 |
| 4 | Publicar las imágenes, la base y los servicios en Google Cloud | `GET /api/v1/health` informa la base conectada |
| 5 | Cargar el colegio piloto | El número de filas por tabla coincide con el origen |
| 6 | Instalar la versión web en el VPS | El dominio responde con HTTPS |
| 7 | Ejecutar las pruebas de aceptación en los dos destinos | Todas las filas de la lista aprobadas |
| 8 | Guardar evidencias y actualizar los informes | Direcciones y capturas incorporadas |

# Conclusiones

La aplicación de la primera unidad evolucionó hacia una arquitectura distribuida sin perder funciones. Separar solo lo que tenía un motivo dio tres microservicios con responsabilidades claras y mantuvo juntas las operaciones que comparten transacciones, lo que evitó una complejidad que el colegio no necesita.

La inteligencia artificial forma parte de un proceso real del colegio. No es una consulta a un servicio externo: recibe señales de los registros diarios, devuelve una probabilidad con sus razones, queda guardada con la versión del modelo y termina en una intervención del tutor. El diseño impide que el servicio reciba datos personales y mantiene el sistema en funcionamiento cuando el servicio falla, algo que se comprobó apagándolo.

Empaquetar los servicios en contenedores permitió ejecutar las mismas imágenes en una computadora, en un clúster de Kubernetes y, con los guiones preparados, en las dos nubes. La instalación desde una copia limpia del repositorio demostró que no depende de una configuración oculta.

Queda por completar la publicación en Google Cloud, AWS y el VPS. Mientras no se ejecute, los requisitos de imágenes publicadas y de despliegue en una plataforma administrada no pueden darse por cumplidos, por más que el procedimiento esté automatizado.

# Recomendaciones

Se recomienda activar cuanto antes las cuentas de las nubes y ejecutar los guiones al menos una vez antes de la sustentación, porque es previsible que el primer despliegue real revele ajustes que el entorno local no muestra.

Conviene repetir en GKE la práctica de Kubernetes, en especial el escalado automático, que no pudo medirse en el clúster local, y borrar el clúster al terminar para no generar costos.

Antes de usar el modelo con estudiantes reales se recomienda solicitar la autorización de la institución y de las familias, anonimizar los datos y volver a medir el desempeño con ellos.

# Referencias

{{referencias}}

# Anexos

## Anexo A. Lista de verificación del segundo avance

La @t:verificacion relaciona cada punto que exige la guía con la sección en que se atiende.

Tabla (verificacion): Lista de verificación de la semana 11
Anchos: 3.4,1.3,3
| Punto de la guía | Estado | Dónde se encuentra |
|---|---|---|
| Aplicación de la semana 6 conservada y mejorada | Cumplido | Capítulo I |
| Diagrama de arquitectura distribuida actualizado | Cumplido | Capítulo III, @f:arq-nube y @f:arq-web |
| Mínimo tres microservicios funcionales | Cumplido | Capítulo IV, @t:servicios |
| API REST documentada y probada | Cumplido | Capítulos V y VIII; `docs/api` |
| Dockerfiles e instrucciones de ejecución | Cumplido | Capítulo VI |
| Imágenes publicadas en un registro aprobado | **Pendiente** | Capítulo VI; construidas y probadas en local |
| IA integrada a un flujo real del negocio | Cumplido | Capítulo VII |
| Pruebas de integración documentadas | Cumplido | Capítulo VIII, @t:integracion |
| Despliegue PaaS o serverless demostrado | **Pendiente** | Capítulo IX, @t:estado-despliegue |
| Prueba de Kubernetes documentada | Cumplido en clúster local | Capítulo IX, @t:k8s-pruebas |
| Seguridad básica de servicios y secretos | Cumplido | Capítulo X |
| Protocolo experimental y métricas definidos | Cumplido | Capítulo XI, @t:protocolo |

## Anexo B. Evidencias y documentos complementarios

La @t:anexos-doc indica dónde está cada documento de la entrega.

Tabla (anexos-doc): Documentos que acompañan a este informe
Anchos: 2.8,4.4
| Documento | Ubicación |
|---|---|
| Código fuente | https://github.com/oscarbalaa/ayni-an |
| Contratos de API en OpenAPI | `SISTEMA WEB/ayni/docs/api` |
| Casos de prueba, uno por uno | `pruebas/casos_prueba.xlsx` |
| Registros de API, imágenes y Kubernetes | `pruebas/evidencias` |
| Esquema y diccionario de la base de datos | `base-datos` |
| Dockerfiles, manifiestos y guiones | `despliegue` |
| Plan de migración | `despliegue/plan_migracion` |
| Manual de usuario, de instalación y técnico | `manuales` |

## Anexo C. Pantallas de la aplicación

Este anexo reúne pantallas de los distintos perfiles: la portada (@f:g-portada), el ingreso (@f:g-ingreso), los inicios del administrador (@f:g-admin) y del estudiante (@f:g-estudiante), el panel de coordinación (@f:g-coordinacion) y los reportes (@f:g-reportes).

{{galeria}}

## Anexo D. Declaración de autenticidad

{{declaracion}}

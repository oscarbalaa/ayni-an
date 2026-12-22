# Resumen ejecutivo

**Problema.** En la Institución Educativa Privada El Señor es mi Pastor, como en muchos colegios, la asistencia, las notas y la conducta se registran por separado. Cuando alguien junta las piezas, el bimestre ya terminó y el margen para ayudar al estudiante es mínimo.

**Solución.** AYNI reúne esa información en una plataforma web. En las semanas 3, 5 y 7 de cada bimestre estima qué estudiantes están en riesgo de terminarlo con baja asistencia o promedio desaprobatorio, explica los factores y registra qué hizo el tutor.

**Módulos principales.** Usuarios, estructura académica, matrículas, asistencia, notas, incidencias y llamadas a Dirección, alertas de riesgo con IA, reportes y configuración. La versión Cloud agrega planes y suscripciones.

**Arquitectura final.** Cuatro servicios en contenedores —académico, inteligencia artificial, archivos y suscripciones— con PostgreSQL 18. La versión Cloud reparte sus componentes entre Google Cloud, como nube principal, y AWS, que ejecuta el servicio de archivos. La versión web corre completa en un servidor virtual.

**Resultados.** Los 82 requisitos funcionales están implementados. La última corrida completa terminó con 1 089 pruebas aprobadas, ninguna fallida y 31 omitidas, y la prueba de carga realizó 41 185 peticiones sin errores. Con datos sintéticos, el modelo superó al motor de reglas (PR-AUC de 0,658 frente a 0,465), sobre todo porque se equivoca menos al avisar. No se demostró que la conducta y las llamadas a Dirección mejoren la predicción.

**Estado del despliegue.** Las dos versiones funcionan y se probaron en local con las mismas imágenes que se publican. La publicación en Google Cloud, AWS y el VPS está automatizada y **pendiente**, porque necesita las cuentas del grupo.

*Palabras clave:* aplicación nativa de la nube, multicloud, microservicios, riesgo académico, inteligencia artificial explicable, observabilidad

# Introducción

Este documento es el informe técnico final de AYNI, el producto que el Grupo 02 desarrolló durante el curso Aplicaciones en la Nube. Cierra un recorrido de tres etapas. En la primera se construyó un sistema académico completo sobre Laravel y MySQL. En la segunda se separó en servicios, se empaquetó en contenedores y se le incorporó inteligencia artificial. En la tercera se preparó para operar en la nube: admite varios colegios, se despliega en dos proveedores, se observa a sí mismo, puede respaldarse y revertirse, y su componente inteligente se evaluó con un experimento reproducible.

Un sistema que se ofrece a varios colegios plantea preguntas que uno instalado en un solo servidor no tenía: cómo garantizar que un colegio no vea los datos de otro, qué ocurre cuando deja de pagar, cuánto cuesta sumar uno más y cómo se entera el equipo de que algo dejó de funcionar antes de que llame el director. Buena parte de este informe responde a esas preguntas.

También se ha procurado que el informe sirva para tomar decisiones y no solo para mostrar logros. Por eso los resultados se presentan con sus condiciones, los costos se identifican como estimaciones, las hipótesis que no se cumplieron aparecen junto a las que sí, y lo que todavía no se ejecutó se señala como pendiente.

El informe se organiza en catorce capítulos. El Capítulo I relaciona lo comprometido con lo implementado. El Capítulo II reúne los conceptos de apoyo. Los Capítulos III a VI describen la arquitectura, la aplicación, los servicios y los datos. Los Capítulos VII y VIII tratan la migración y el despliegue. Los Capítulos IX a XIII abordan la seguridad, la observabilidad, las pruebas, los costos y la operación. El Capítulo XIV presenta la investigación experimental. Después se describe el artículo científico y se exponen las conclusiones, las referencias y los anexos.

# Capítulo: Requerimientos y trazabilidad

{{trazabilidad}}

{{casos-nuevos}}

# Capítulo: Marco conceptual

{{fundamentos}}

# Capítulo: Arquitectura final

{{arquitectura}}

# Capítulo: Aplicación y módulos

{{modulos}}

# Capítulo: Microservicios y API

{{microservicios}}

{{api}}

## Integración de la inteligencia artificial

El servicio de IA recibe catorce señales numéricas de cada estudiante y devuelve la probabilidad de riesgo, el nivel y la contribución de cada factor. La @f:detalle-alerta muestra el resultado tal como lo ve el tutor. Si el servicio no responde, el sistema utiliza el motor de reglas y lo registra.

![Detalle de una alerta con los factores que explican el riesgo](../manual/capturas/pc/51-admin-detalle-alerta.png){detalle-alerta alto=0.95}
Nota: Captura del sistema implementado, con datos sintéticos.

Cada predicción se guarda con la versión del modelo que la produjo, de modo que siempre es posible saber por qué se avisó algo.

{{flujo}}

# Capítulo: Datos y almacenamiento

{{datos}}

# Capítulo: Migración a la nube

{{migracion}}

# Capítulo: Despliegue en dos plataformas

{{despliegue}}

{{contenedores}}

{{kubernetes}}

# Capítulo: Seguridad

{{seguridad}}

# Capítulo: Observabilidad

{{observabilidad}}

# Capítulo: Pruebas funcionales y técnicas

{{pruebas}}

{{carga}}

# Capítulo: Costos y decisiones

{{costos}}

# Capítulo: Operación y recuperación

{{operacion}}

# Capítulo: Investigación experimental

{{investigacion}}

{{resultados-ia}}

# Artículo científico

El manuscrito completo se entrega como documento aparte, con el título *Predicción explicable del riesgo académico dentro del bimestre: evaluación de un modelo monótono frente a reglas en una plataforma multicloud*. Contiene introducción, trabajos relacionados, metodología, propuesta, resultados, discusión, conclusiones y referencias, y utiliza los mismos datos y resultados de este informe.

El artículo no ha sido enviado ni aceptado por ninguna revista. Antes de enviarlo habría que adaptarlo a las instrucciones de la publicación elegida y, sobre todo, repetir el experimento con datos reales, porque los resultados con datos sintéticos validan el procedimiento y no la capacidad de acertar en un colegio.

# Conclusiones y trabajo futuro

## Logros

AYNI pasó de ser una aplicación única a un conjunto de cuatro servicios sin perder ninguna función de la primera unidad. La decisión de separar solo lo que tenía un motivo propio mantuvo simple lo que debía ser simple: registrar asistencia y notas sigue siendo una transacción en una sola base de datos.

El mismo código atiende a un colegio en un servidor económico y a varios en la nube. La separación por esquemas convierte un posible error de programación en un fallo visible y no en una filtración de datos de menores, que era el riesgo más grave de abrir el sistema a varias instituciones.

La inteligencia artificial quedó integrada en el trabajo del tutor: avisa, explica, deja registro y tiene un respaldo cuando falla. La prueba con el servicio apagado demostró que ese respaldo funciona y que el equipo se entera en menos de dos minutos.

El experimento respondió la pregunta planteada. Con los datos sintéticos disponibles, el modelo ordena mejor que las reglas a los estudiantes en riesgo y reduce en 39 % los avisos equivocados del nivel alto. No los detecta antes ni en una proporción claramente mayor, y ese resultado se informa con la misma claridad que el favorable.

## Limitaciones

La publicación en Google Cloud, AWS y el VPS no se ha ejecutado, y con ella quedan pendientes las mediciones de latencia y disponibilidad en la nube, así como las capturas de sus paneles. Los datos son sintéticos y no se ha validado el modelo en un colegio real. Laravel 10 no recibe parches de seguridad. El pago es simulado, los precios no se han contrastado con clientes y los textos en quechua necesitan la revisión de un hablante nativo.

## Trabajo futuro

1. Publicar en las nubes, repetir la prueba de carga contra las direcciones públicas y medir la disponibilidad durante al menos un mes.
2. Realizar un piloto con datos reales, autorizados y anonimizados, y repetir el experimento sin cambiar el protocolo.
3. Pedir a los tutores que valoren si las explicaciones coinciden con su criterio, que es la hipótesis que quedó sin evaluar.
4. Medir si las alertas atendidas cambian el resultado del bimestre.
5. Actualizar PHP y Laravel a versiones vigentes.
6. Incorporar una pasarela de pagos real, facturación electrónica y un portal para las familias.

# Referencias

{{referencias}}

# Anexos

## Anexo A. Lista de verificación del producto final

La @t:verificacion relaciona cada punto de la guía con la parte del informe que lo atiende.

Tabla (verificacion): Lista de verificación de la semana 16
Anchos: 3.2,1.7,2.8
| Punto de la guía | Estado | Dónde se encuentra |
|---|---|---|
| Aplicación completa, accesible y estable | Cumplido en local; publicación **pendiente** | Capítulos IV y VIII |
| Código fuente y documentación actualizados | Cumplido | Repositorio |
| APIs y microservicios integrados | Cumplido | Capítulo V |
| Componente de IA operativo y evaluado | Cumplido, con datos sintéticos | Capítulos V y XIV |
| Persistencia en la nube y almacenamiento configurados | Configurado; ejecución **pendiente** | Capítulo VI |
| Dos plataformas Cloud demostradas | **Pendiente** | Capítulo VIII, @t:estado-despliegue |
| Seguridad y gestión de secretos | Cumplido | Capítulo IX |
| Registros, métricas, panel y alerta | Cumplido en local; en la nube, **pendiente** | Capítulo X |
| Plan de migración a la nube | Cumplido | Capítulo VII y documento aparte |
| Pruebas funcionales y técnicas reproducibles | Cumplido en local | Capítulo XI |
| Costos, riesgos y decisiones documentados | Cumplido, como estimación | Capítulos VII y XII |
| Manual de usuario y manual técnico | Cumplido | Carpeta `manuales` |
| Investigación con datos y resultados reales | Resultados reales de una ejecución sobre datos sintéticos | Capítulo XIV |
| Artículo científico completo | Cumplido | Documento aparte |

## Anexo B. Documentos y enlaces

La @t:anexos-doc indica dónde está cada documento de la entrega.

Tabla (anexos-doc): Documentos que acompañan a este informe
Anchos: 2.8,4.4
| Documento | Ubicación |
|---|---|
| Código fuente | https://github.com/oscarbalaa/ayni-an |
| Artículo científico | `informe/Articulo_cientifico_Grupo_02` |
| Manual de usuario, de instalación y técnico | `manuales` |
| Plan de migración, Dockerfiles, manifiestos y guiones | `despliegue` |
| Esquema, migraciones y diccionario de datos | `base-datos` |
| Casos de prueba y evidencias | `pruebas` |
| Contratos de API en OpenAPI | `SISTEMA WEB/ayni/docs/api` |
| Conjunto de datos, entrenamiento y métricas | `SISTEMA WEB/ayni/servicios/ia/entrenamiento` |

## Anexo C. Pantallas de la aplicación

Este anexo reúne pantallas de los distintos perfiles: la portada (@f:g-portada), el ingreso (@f:g-ingreso), los inicios del administrador (@f:g-admin) y del estudiante (@f:g-estudiante), el panel de coordinación (@f:g-coordinacion) y los reportes (@f:g-reportes).

{{galeria}}

## Anexo D. Declaración de autenticidad

{{declaracion}}

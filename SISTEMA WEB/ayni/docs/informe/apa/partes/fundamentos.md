## Computación en la nube y modelos de servicio

El Instituto Nacional de Estándares y Tecnología de los Estados Unidos define la computación en la nube como un modelo que permite acceder por la red, bajo demanda, a recursos informáticos compartidos que se aprovisionan y liberan con un esfuerzo mínimo de gestión (Mell & Grance, 2011). La misma definición distingue tres modelos de servicio según lo que administra el cliente: infraestructura (IaaS), plataforma (PaaS) y software (SaaS). AYNI usa los tres a la vez, y esa es una de las diferencias con la primera unidad: la versión web corre sobre un servidor virtual, que es IaaS; la versión Cloud ejecuta sus contenedores en servicios administrados, que corresponden a PaaS y a cómputo sin servidor; y los colegios la reciben como SaaS, desde el navegador y por suscripción.

El cómputo sin servidor (*serverless*) lleva más lejos la idea de la plataforma administrada: el proveedor crea y retira instancias según las peticiones que llegan y cobra por el tiempo de uso, de modo que un servicio sin tráfico puede bajar a cero. Ese comportamiento se ajusta a un colegio, cuya actividad se concentra en la entrada a clases y en el cierre de cada bimestre. Su costo es el arranque en frío, es decir, la demora de la primera petición cuando no hay ninguna instancia encendida.

## Microservicios

Un microservicio es un servicio pequeño que se despliega de forma independiente, se organiza alrededor de una capacidad del negocio y se comunica con los demás mediante mecanismos ligeros, por lo general HTTP (Lewis & Fowler, 2014). Newman (2021) advierte que la independencia tiene un precio: la red falla, los datos dejan de compartir transacciones y la operación se vuelve más compleja. Por eso recomienda separar un servicio solo cuando se obtiene un beneficio concreto, como escalar una parte, usar otra tecnología o aislar una falla.

El grupo adoptó ese criterio. No se dividió la aplicación por tablas ni por pantallas. Se conservó un servicio académico que reúne lo que comparte transacciones y se separaron tres responsabilidades que tienen un ciclo de vida propio: la predicción del riesgo, el almacenamiento de archivos y la gestión de suscripciones.

## Contenedores y orquestación

Un contenedor empaqueta una aplicación con sus dependencias y la ejecuta aislada sobre el núcleo del sistema anfitrión, de forma más ligera que una máquina virtual (Merkel, 2014). La imagen es inmutable: la que pasó las pruebas en la computadora del desarrollador es la misma que se publica. Esta propiedad hace posible que AYNI tenga dos destinos de despliegue sin mantener dos códigos.

Cuando los contenedores son varios hace falta un orquestador que los distribuya, los reinicie y los actualice. Kubernetes describe el estado deseado en manifiestos y trabaja de manera continua para alcanzarlo (Burns et al., 2016). Sus objetos principales son el Pod, que agrupa contenedores; el Deployment, que mantiene un número de réplicas y permite publicar y revertir versiones; el Service, que ofrece una dirección estable; y el HorizontalPodAutoscaler, que ajusta las réplicas según la carga (The Kubernetes Authors, s.f.).

## Multitenencia y multicloud

Una aplicación es multitenant cuando una misma instalación atiende a varias organizaciones y mantiene separados sus datos y su configuración. Existen tres formas habituales de separarlos en una base relacional: una base por cliente, un esquema por cliente o una columna que identifica al cliente en cada tabla. La primera aísla más y cuesta más; la última es la más barata, pero confía en que ninguna consulta olvide el filtro.

El término multicloud describe el uso de servicios de más de un proveedor. La guía del curso pide diferenciar tres situaciones que suelen confundirse: el multicloud real, en el que cada proveedor ejecuta componentes funcionales del producto; el despliegue en dos plataformas, en el que el mismo producto se instala dos veces; y el uso de servicios auxiliares, como un repositorio de código o un servidor de correo. AYNI presenta las tres situaciones y este informe las distingue de forma expresa.

## Alerta temprana, desbalance de clases y explicabilidad

Los sistemas de alerta temprana escolar se apoyan en señales que los colegios ya registran. Balfanz et al. (2007) mostraron, en escuelas de Filadelfia, que una asistencia baja, una mala conducta o la desaprobación de un curso clave en sexto grado bastaban para anticipar una parte importante de los abandonos posteriores. Course Signals llevó la idea a la universidad con un semáforo visible para cada estudiante (Arnold & Pistilli, 2012). Estos antecedentes justifican que AYNI combine asistencia, rendimiento y conducta.

El riesgo es un suceso poco frecuente: la mayoría de los estudiantes termina el bimestre sin dificultades. Con clases desbalanceadas la exactitud engaña, porque un modelo que nunca avisa acertaría casi siempre. Saito y Rehmsmeier (2015) demostraron que la curva de precisión y sensibilidad describe mejor que la curva ROC el comportamiento de un clasificador en esas condiciones, y por ello este proyecto adopta el área bajo esa curva (PR-AUC) como métrica principal.

Una alerta que no se entiende no cambia la conducta de nadie. La inteligencia artificial explicable busca justificar cada predicción; Lundberg y Lee (2017) propusieron hacerlo con contribuciones por variable que, sumadas, dan el resultado del modelo. AYNI aplica esa misma propiedad aditiva a sus árboles de decisión, de modo que el tutor ve cuánto sube o baja el riesgo cada factor.

## Estrategia

El plan completo es un documento aparte, *Plan de migración a la nube*; aquí se resume. Se compararon tres estrategias (@t:estrategias) y se eligió *replatform* para la versión Cloud: se conserva el código y se cambian la base de datos, los archivos y la forma de desplegar.

Tabla (estrategias): Estrategias de migración evaluadas
Anchos: 1.6,2,2.2,2
| Estrategia | A favor | En contra | Decisión |
|---|---|---|---|
| *Rehost* a una máquina virtual | Rápida y sin cambios | Hay que administrar el servidor; no aprovecha los servicios de la nube | La cubre la versión web en el VPS |
| *Replatform* a servicios administrados | Menos operación, pago por uso y mismo código | Obliga a sacar los archivos del disco | Elegida para la versión Cloud |
| *Refactor* completo a microservicios | Máxima independencia | Transacciones distribuidas sin beneficio para un colegio | Descartada; solo se separó lo que tenía motivo |

## Compatibilidad y cambios realizados

Antes de migrar se revisó qué partes de la aplicación dependían del entorno anterior. La @t:compatibilidad presenta los hallazgos principales y lo que se hizo con cada uno.

Tabla (compatibilidad): Hallazgos de compatibilidad y solución aplicada
Anchos: 1.6,2.8,3
| Tema | Hallazgo | Solución |
|---|---|---|
| Consultas propias de MySQL | Funciones de fecha, `ON DUPLICATE KEY`, comparación sin tildes e índices únicos condicionales | Se reescribieron para PostgreSQL; la comparación sin tildes usa una colación ICU |
| Errores dentro de una transacción | PostgreSQL anula toda la transacción si una consulta falla | Puntos de guardado donde se espera un posible duplicado |
| Archivos en el disco | Un contenedor de Cloud Run no conserva su disco | Servicio de archivos con S3 |
| Tamaño de los archivos | Lambda recibe hasta 6 MB por petición | Tope de 4 MB en la versión Cloud y de 10 MB en la web |
| Textos del colegio en el código | Nombre y logo fijos | Configuración propia de cada colegio |

## Elección de la segunda nube

El curso establece Google Cloud como nube principal. Para la segunda se compararon tres proveedores (@t:segunda-nube). Se eligió AWS porque la interfaz de S3 es la que imitan los demás servicios de objetos, lo que evita atar el servicio a un proveedor, y porque Lambda ejecuta la misma imagen de contenedor y entrega una dirección con HTTPS.

Tabla (segunda-nube): Comparación de proveedores para la segunda nube
Anchos: 1.8,2.2,1.8,1.9
| Criterio | AWS | Azure | Oracle Cloud |
|---|---|---|---|
| Almacenamiento de objetos | S3, la interfaz de referencia | Blob Storage, con interfaz propia | Compatible con S3 en parte |
| Cómputo sin servidor con la misma imagen | Lambda acepta imágenes y ofrece una dirección con HTTPS | Container Apps | Functions, con su propio formato |
| Costo para la demostración | Centavos al mes y crédito para cuentas nuevas | Similar | Nivel gratuito amplio, con cupos según la región |
| Experiencia del grupo | Amplia | Media | Baja |

## Secuencia y reversión

La migración sigue este orden: respaldo comprobado, servicio de archivos en AWS, servicios y base en Google Cloud, datos del colegio piloto, versión web en el VPS, pruebas de aceptación y retiro del entorno anterior. Durante la primera semana, el sistema anterior queda encendido. Volver atrás consiste en apuntar el dominio a la dirección previa o, en Cloud Run, en dirigir el tráfico a la revisión anterior.

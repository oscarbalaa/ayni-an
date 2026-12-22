# Resumen

AYNI nació en la Unidad I como una aplicación Laravel con MySQL en un VPS. Este plan describe cómo pasó a PostgreSQL y microservicios y cómo se lleva a dos destinos: un **VPS nuevo** para la versión web y **Google Cloud con AWS** para la versión Cloud.

La @t:resumen responde las preguntas principales.

Tabla (resumen): Resumen del plan de migración
| Pregunta | Respuesta |
|---|---|
| Qué se migra | Aplicación, base de datos, archivos y configuración |
| Estrategia | *Replatform*: se conserva el código y se cambian la base, los archivos y la forma de desplegar |
| Nube principal | Google Cloud |
| Segunda nube | AWS, con un componente funcional: el servicio de archivos |
| Interrupción prevista | Ninguna para usuarios nuevos; hasta 30 minutos al pasar el dominio de la versión web |
| Cómo se vuelve atrás | El entorno anterior queda encendido hasta aceptar el nuevo |

# Capítulo: Inventario

## Aplicación

La @t:inv-app enumera los componentes de la aplicación.

Tabla (inv-app): Inventario de la aplicación
| Componente | Versión | Observación |
|---|---|---|
| PHP | 8.1 | Fijado por el hosting de la Unidad I |
| Laravel | 10 | Última versión compatible con PHP 8.1 |
| React, Vite y TypeScript | 19, 8 y 6 | Se compila una vez y se sirve como archivos estáticos |
| Python y FastAPI | 3.13 | Servicios de IA, archivos y suscripciones |
| Apache | 2.4 | Dentro de la imagen, con el mismo `.htaccess` |

## Datos, archivos y configuración

La @t:inv-datos indica de dónde sale y adónde va cada elemento.

Tabla (inv-datos): Inventario de datos, archivos y configuración
| Elemento | Origen (Unidad I) | Destino web | Destino Cloud |
|---|---|---|---|
| Base de datos | MySQL 8, 42 tablas | PostgreSQL 18, 44 tablas | Cloud SQL, 44 tablas por colegio y 6 de la plataforma |
| Volumen de datos | Demostración | 535 estudiantes sintéticos, 3 años | El mismo colegio piloto y los que se registren |
| Archivos | Carpeta `storage/app` | Volumen del servicio de archivos | Bucket S3 |
| Configuración | `backend/.env` | `.env.vps` | Variables de Cloud Run y Secret Manager |
| Correo | SMTP de Gmail | Igual | Igual |
| Dominio y HTTPS | CloudPanel | Caddy con Let's Encrypt | Certificado de Cloud Run |

# Capítulo: Evaluación de compatibilidad

La @t:compat reúne lo que dependía del entorno anterior y cómo se resolvió.

Tabla (compat): Evaluación de compatibilidad
| Tema | Hallazgo | Qué se hizo |
|---|---|---|
| Extensiones de PHP | Falta `pdo_pgsql` | Se instala en la imagen, junto con `gd`, `intl`, `zip`, `bcmath`, `exif` y `opcache` |
| SQL propio de MySQL | Funciones de fecha, `ON DUPLICATE KEY`, comparación sin tildes, índices únicos condicionales | Se reescribieron para PostgreSQL; la comparación sin tildes usa una colación ICU |
| Errores dentro de transacciones | PostgreSQL anula toda la transacción si una consulta falla | Puntos de guardado donde se espera un posible duplicado |
| Archivos en el disco | Un contenedor de Cloud Run no conserva su disco | Servicio de archivos con S3 |
| Sesiones | Se guardan como tokens en la base | No requieren cambios: cualquier instancia atiende cualquier petición |
| Captcha | Se guarda en la base | Igual |
| Tareas programadas | El cierre de bimestre se hace en la primera petición del día | Se conserva. Solo los vencimientos usan Cloud Scheduler |
| Tamaño de archivos | Lambda recibe hasta 6 MB | Tope de 4 MB en la versión Cloud y de 10 MB en la web |
| Textos del colegio en el código | Nombre y logo fijos | Pasaron a la configuración de cada colegio |

# Capítulo: Estrategia y elección de las nubes

Se compararon tres estrategias, que presenta la @t:estrategias.

Tabla (estrategias): Estrategias de migración evaluadas
| Estrategia | A favor | En contra | Decisión |
|---|---|---|---|
| *Rehost* a una VM de Compute Engine | Rápida, sin cambios | Hay que administrar el servidor; no aprovecha la nube | Es lo que ya cubre la versión web en el VPS |
| *Replatform* a servicios administrados | Menos operación, paga por uso, conserva el código | Obliga a sacar los archivos del disco | **Elegida para la versión Cloud** |
| *Refactor* completo a microservicios | Máxima independencia | Transacciones distribuidas sin beneficio para un colegio | Descartada; solo se separó lo que tenía motivo |

**Por qué Google Cloud es la principal.** Lo pide el curso, y además Cloud Run ejecuta los contenedores que ya existen, baja a cero y publica con HTTPS sin configurar un balanceador.

**Por qué AWS es la segunda.** La @t:nubes compara las tres opciones evaluadas.

Tabla (nubes): Comparación de proveedores para la segunda nube
| Criterio | AWS | Azure | Oracle Cloud |
|---|---|---|---|
| Almacenamiento de objetos | S3: la interfaz que imitan los demás, así el servicio no queda atado | Blob Storage, interfaz propia | Compatible con S3 en parte |
| Cómputo sin servidor con la misma imagen | Lambda acepta imágenes y da una URL con HTTPS | Container Apps | Functions, con su propio formato |
| Costo para la demostración | Centavos al mes y crédito para cuentas nuevas | Similar | Nivel gratuito amplio, con cupos según región |
| Documentación y experiencia del grupo | Amplia | Media | Baja |

AWS no se usa como respaldo ni como adorno: **todo archivo que se sube en la versión Cloud pasa por Lambda y queda en S3**. Si se apaga AWS, AYNI deja de aceptar archivos. Es un caso de **multicloud real por componentes**: dos proveedores ejecutan partes distintas del mismo producto. La versión web en el VPS es un **segundo despliegue** del producto, no parte de ese multicloud. GitHub y Gmail son **servicios auxiliares**.

# Capítulo: Arquitectura objetivo

La @f:nube muestra el destino de la versión Cloud y la @f:web, el de la versión web.

![Arquitectura de la versión Cloud](diagramas/arquitectura-nube.png){nube horizontal}

![Arquitectura de la versión web](diagramas/arquitectura-web.png){web}

Quedan fuera de la nube el desarrollo y las pruebas, que corren en la computadora de cada integrante con las mismas imágenes.

# Capítulo: Secuencia

La @t:secuencia ordena las actividades y asigna un responsable a cada una.

Tabla (secuencia): Secuencia de la migración
| Paso | Actividad | Comando o lugar | Responsable |
|---|---|---|---|
| 1 | Respaldar el sistema actual y comprobar que el respaldo se restaura | Panel, opciones 15 y 16 | Oscar |
| 2 | Crear las cuentas y proyectos, y poner una alerta de presupuesto | Consolas de Google Cloud y AWS | Oscar |
| 3 | Comprar el VPS KVM 1 en São Paulo con Ubuntu 24.04 | Hostinger | Oscar |
| 4 | Pasar todas las pruebas en local con las imágenes que se van a publicar | Panel, opción 10 | Sebastián |
| 5 | Publicar el servicio de archivos | `despliegue/aws/desplegar.sh` | Oscar |
| 6 | Publicar imágenes, secretos, base y servicios en Google Cloud | `despliegue/gcp/desplegar.sh` | Oscar |
| 7 | Cargar el colegio piloto en la versión Cloud | Lo hace el paso 6 si se define `CLAVE_PILOTO` | Oscar |
| 8 | Apuntar el dominio al VPS y publicar la versión web | `despliegue/vps/instalar.sh dominio` | Oscar |
| 9 | Pruebas de aceptación en los dos destinos | Lista de este documento | Todo el grupo |
| 10 | Guardar evidencias y entregar los accesos al docente | Informe, anexos | José |
| 11 | Apagar el entorno anterior una semana después de aceptar | CloudPanel | Oscar |

**Paso de los datos de MySQL a PostgreSQL.** Las migraciones de Laravel crean la estructura y `php artisan ayni:cargar-colegio` carga los datos que el grupo ya convirtió a PostgreSQL. Después se comparan las cantidades por tabla con las del origen.

# Capítulo: Seguridad

- **SSH:** solo con llave; el cortafuegos del VPS abre 22, 80 y 443.
- **Base de datos:** en el VPS no se publica; en Google Cloud solo se llega por el conector de Cloud SQL con una cuenta de servicio autorizada.
- **Permisos mínimos:** una cuenta de servicio por componente; el rol de Lambda solo puede usar su bucket.
- **Secretos:** se generan al desplegar y se guardan en Secret Manager, en CloudFormation (oculto) o en `.env.vps`. No se envían por chat ni se suben al repositorio.
- **HTTPS** en todos los puntos públicos, con renovación automática.
- **Datos:** solo sintéticos hasta tener la autorización del colegio.
- **Accesos del docente:** una cuenta de administrador del sistema y el acceso a la base por `/bd/`, protegido con dos contraseñas. Se entregan en privado.

# Capítulo: Pruebas de aceptación

La @t:aceptacion se completa en cada destino después de publicar.

Tabla (aceptacion): Pruebas de aceptación
| N.º | Prueba | Resultado esperado | Web | Cloud |
|---|---|---|---|---|
| 1 | Abrir la dirección con `https://` | Carga sin advertencias | ☐ | ☐ |
| 2 | `GET /api/v1/health` | `estado: ok` y base conectada | ☐ | ☐ |
| 3 | Ingresar como administrador, docente y estudiante | Cada uno ve solo su menú | ☐ | ☐ |
| 4 | Registrar asistencia y volver a entrar | El dato sigue ahí | ☐ | ☐ |
| 5 | Subir un PDF y descargarlo | Es el mismo archivo; en Cloud aparece en S3 | ☐ | ☐ |
| 6 | Registrar una llamada a Dirección y recalcular el riesgo | Cambia la evaluación y muestra factores | ☐ | ☐ |
| 7 | Apagar la IA y recalcular | Responde con el motor de reglas | ☐ | ☐ |
| 8 | Registrar un colegio nuevo y entrar | Espacio vacío y separado del piloto | No aplica | ☐ |
| 9 | Usar el token de un colegio en otro | 401 | No aplica | ☐ |
| 10 | Contar filas por tabla | Igual que el origen | ☐ | ☐ |
| 11 | Provocar una alerta de disponibilidad | Llega el correo | ☐ | ☐ |
| 12 | Restaurar un respaldo | Los datos vuelven al momento del respaldo | ☐ | ☐ |

Se acepta un destino cuando pasan todas las filas que le corresponden.

# Capítulo: Riesgos y reversión

La @t:riesgos presenta los riesgos identificados.

Tabla (riesgos): Riesgos y respuesta
| Riesgo | Prob. | Impacto | Prevención | Si ocurre |
|---|---|---|---|---|
| Pérdida de datos al pasar de base | Baja | Alto | Respaldo comprobado y conteo por tabla | Volver a cargar desde el respaldo |
| Consulta que funcionaba en MySQL y falla en PostgreSQL | Media | Medio | Toda la suite de pruebas corre sobre PostgreSQL 18 | Corregir y publicar; mientras, revisión anterior |
| Costo inesperado | Media | Medio | Alerta de presupuesto, máximo de 3 instancias, clúster solo durante la práctica | Bajar instancias o apagar servicios |
| Memoria insuficiente en el KVM 1 | Media | Medio | Límite por contenedor y 2 GB de intercambio | Apagar el monitoreo o subir a KVM 2 |
| Caída de AWS | Baja | Medio | El resto de AYNI no depende de los archivos | Avisar; el servicio se puede correr en Cloud Run con el mismo bucket u otro |
| Arranque en frío durante la exposición | Alta | Bajo | `MINIMO=1` ese día | Volver a cargar la página |
| Fuga de un secreto | Baja | Alto | Fuera del repositorio | Cambiarlo en el gestor y volver a publicar |

**Reversión.** Durante la primera semana el sistema anterior queda encendido. Para volver:

1. Apuntar el dominio a la dirección anterior.
2. En Cloud Run, dirigir el tráfico a la revisión anterior.
3. Si se escribieron datos en el destino nuevo, exportarlos antes de apagarlo y decidir con el colegio cuáles pasar.

# Capítulo: Costos

La @t:costos usa precios de lista consultados el 22 de diciembre de 2026 en las páginas oficiales de cada proveedor. Son **estimaciones**, no facturas: el costo real se confirma con el uso.

Tabla (costos): Estimación del costo mensual
| Recurso | Precio de lista | Supuesto | Al mes (USD) |
|---|---|---|---|
| **Versión web** | | | |
| VPS Hostinger KVM 1 (1 vCPU, 4 GB, 50 GB) | 6,49 al mes, pagando 24 meses (155,76); renueva a 11,99 | Un servidor | **6,49** |
| **Versión Cloud** | | | |
| Cloud SQL `db-f1-micro` | 0,0105 por hora | Encendida todo el mes (730 h) | 7,67 |
| Disco SSD de Cloud SQL | 0,000232877 por GiB y hora | 10 GiB | 1,70 |
| Cloud Run (3 servicios) | Gratis hasta el límite mensual | Sin instancias mínimas y con el tráfico de una demostración | 0,00 |
| Amazon S3 | 0,023 por GB | 5 GB | 0,12 |
| AWS Lambda | Por petición y duración, con nivel gratuito | Uso de demostración | 0,00 |
| Artifact Registry, Secret Manager, Scheduler, copias y tráfico | Por uso | Margen estimado por el grupo | 2,00 |
| **Total Cloud con uso de demostración** | | | **≈ 11,50** |
| Práctica de GKE | 0,10 por hora de clúster, con 74,40 de crédito mensual; los pods se cobran aparte | Unas horas y se borra | < 1,00 |

Google Cloud ofrece 300 USD de crédito a cuentas nuevas y AWS 100 USD al crearla y hasta 100 más, de modo que la demostración no debería generar cobros.

**Qué hace crecer el costo:** la base de datos, porque está siempre encendida; las instancias mínimas de Cloud Run; y el tráfico de archivos hacia afuera.

**Decisiones de optimización:**

- Cloud Run baja a cero. Antes de la exposición se fija una instancia mínima (`MINIMO=1`) para evitar el arranque en frío, y después se quita.
- La base es la más pequeña. Google no cubre este tamaño con su acuerdo de servicio, así que un colegio que pague debe pasar a `db-custom-1-3840`.
- Los esquemas comparten la misma instancia: sumar un colegio casi no aumenta el costo fijo.
- El modelo de IA se evalúa sin scikit-learn, con una imagen y una memoria pequeñas.
- El clúster de Kubernetes existe solo durante la práctica.

**Límites configurados:** 3 instancias por servicio, 4 MB por archivo en la versión Cloud (Lambda recibe hasta 6 MB por petición y el archivo viaja codificado) y los topes de estudiantes, espacio y predicciones de cada plan.

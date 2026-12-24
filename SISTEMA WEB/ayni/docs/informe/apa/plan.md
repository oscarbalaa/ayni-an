# Resumen

AYNI nació en la Unidad I como una aplicación Laravel con MySQL en un VPS. Este plan describe cómo pasó a PostgreSQL y microservicios y cómo se llevó a dos destinos: un **VPS** para la versión web y **Google Cloud con AWS** para la versión Cloud.

La @t:resumen responde las preguntas principales.

Tabla (resumen): Resumen del plan de migración
| Pregunta | Respuesta |
|---|---|
| Qué se migra | Aplicación, base de datos, archivos y configuración |
| Estrategia | *Replatform*: se conserva el código y se cambian la base, los archivos y la forma de desplegar |
| Nube principal | Google Cloud |
| Segunda nube | AWS, con un componente funcional: el almacenamiento de archivos en S3 |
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
| Configuración | `backend/.env` | Variables de Coolify | Variables de Cloud Run y Secret Manager |
| Correo | SMTP de Gmail | Igual | Igual |
| Dominio y HTTPS | CloudPanel | Coolify con Let's Encrypt | Certificado de Cloud Run |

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
| Tamaño de archivos | Los servicios sin servidor limitan cada petición, y el archivo pasa de una nube a otra | Tope de 4 MB en la versión Cloud y de 10 MB en la web |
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
| Acceso desde Google Cloud sin guardar claves | Rol de IAM que acepta la identidad de Google | Identidad federada de Entra ID | No se evaluó |
| Costo para la demostración | Centavos al mes y crédito para cuentas nuevas | Similar | Nivel gratuito amplio, con cupos según región |
| Documentación y experiencia del grupo | Amplia | Media | Baja |

AWS no se usa como respaldo ni como adorno: **todo archivo que se sube en la versión Cloud queda en S3**. Si se apaga AWS, AYNI deja de aceptar archivos; las notas, la asistencia y las alertas siguen. Es un caso de **multicloud real por componentes**: dos proveedores ejecutan partes distintas del mismo producto. La versión web en el VPS es un **segundo despliegue** del producto, no parte de ese multicloud. GitHub, Cloudflare y Gmail son **servicios auxiliares**.

**Alternativa ensayada.** El 23 de diciembre de 2026 se probó una copia completa en un servidor EC2 de AWS. Se descartó porque costaba cerca de 70 dólares al mes solo por el servidor y no integraba las nubes. Está detenida.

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
| 3 | Sacar una copia completa del VPS (KVM 2, Campinas, Ubuntu 24.04) | hPanel de Hostinger | Oscar |
| 4 | Pasar todas las pruebas en local con las imágenes que se van a publicar | Panel, opción 10 | Sebastián |
| 5 | Publicar imágenes, secretos, base y servicios en Google Cloud | `despliegue/gcp/desplegar.sh` | Oscar |
| 6 | Crear el bucket y el rol en AWS, y pasar a S3 el servicio de archivos | `despliegue/aws/rol-google.yaml` en CloudFormation | Oscar |
| 7 | Cargar el colegio piloto en la versión Cloud | Lo hace el paso 5 si se define `CLAVE_PILOTO` | Oscar |
| 8 | Apuntar el dominio al VPS y publicar la versión web | Proyecto AYNI en Coolify, con `docker-compose.coolify.yml` | Oscar |
| 9 | Pruebas de aceptación en los dos destinos | Lista de este documento | Todo el grupo |
| 10 | Guardar evidencias y entregar los accesos al docente | Informe, anexos | José |
| 11 | Activar las versiones del bucket y una alerta de gasto en AWS | Consola de AWS | Oscar |
| 12 | Apagar el entorno anterior una semana después de aceptar | CloudPanel | Oscar |

**Paso de los datos de MySQL a PostgreSQL.** Las migraciones de Laravel crean la estructura y `php artisan ayni:cargar-colegio` carga los datos que el grupo ya convirtió a PostgreSQL. Después se comparan las cantidades por tabla con las del origen.

# Capítulo: Seguridad

- **SSH:** solo con llave; el cortafuegos del VPS abre 22, 80 y 443.
- **Base de datos:** en el VPS no se publica; en Google Cloud solo se llega por el conector de Cloud SQL con una cuenta de servicio autorizada.
- **Permisos mínimos:** una cuenta de servicio por componente; el rol de AWS solo puede usar un bucket y solo lo acepta la cuenta del servicio de archivos, con credenciales de una hora.
- **Secretos:** se generan al desplegar y se guardan en Secret Manager o en Coolify. No hay claves de AWS que guardar. No se envían por chat ni se suben al repositorio.
- **HTTPS** en todos los puntos públicos, con renovación automática.
- **Datos:** solo sintéticos hasta tener la autorización del colegio.
- **Accesos del docente:** una cuenta de administrador del sistema y el acceso a la base por `/bd/`, protegido con dos contraseñas. Se entregan en privado.

# Capítulo: Pruebas de aceptación

La @t:aceptacion se completa en cada destino después de publicar. Refleja el estado del 24 de diciembre de 2026.

Tabla (aceptacion): Pruebas de aceptación
| N.º | Prueba | Resultado esperado | Web | Cloud |
|---|---|---|---|---|
| 1 | Abrir la dirección con `https://` | Carga sin advertencias | Correcta | Correcta |
| 2 | `GET /api/v1/health` | `estado: ok` y base conectada | Correcta | Correcta |
| 3 | Ingresar como administrador, docente y estudiante | Cada uno ve solo su menú | Pendiente | Pendiente |
| 4 | Registrar asistencia y volver a entrar | El dato sigue ahí | Pendiente | Pendiente |
| 5 | Subir un PDF y descargarlo | Es el mismo archivo; en Cloud aparece en S3 | Pendiente | Correcta con un archivo de texto, desde el servicio |
| 6 | Registrar una llamada a Dirección y recalcular el riesgo | Cambia la evaluación y muestra factores | Pendiente | Pendiente |
| 7 | Apagar la IA y recalcular | Responde con el motor de reglas | Pendiente | Pendiente |
| 8 | Registrar un colegio nuevo y entrar | Espacio vacío y separado del piloto | No aplica | Pendiente |
| 9 | Usar el token de un colegio en otro | 401 | No aplica | Pendiente |
| 10 | Contar filas por tabla | Igual que el origen | 535 estudiantes | 535 estudiantes |
| 11 | Provocar una alerta de disponibilidad | Llega el correo | Pendiente | Pendiente |
| 12 | Restaurar un respaldo | Los datos vuelven al momento del respaldo | Pendiente | Pendiente |

Se acepta un destino cuando pasan todas las filas que le corresponden. Las filas pendientes se probaron en local, no en las direcciones publicadas.

# Capítulo: Riesgos y reversión

La @t:riesgos presenta los riesgos identificados.

Tabla (riesgos): Riesgos y respuesta
| Riesgo | Prob. | Impacto | Prevención | Si ocurre |
|---|---|---|---|---|
| Pérdida de datos al pasar de base | Baja | Alto | Respaldo comprobado y conteo por tabla | Volver a cargar desde el respaldo |
| Consulta que funcionaba en MySQL y falla en PostgreSQL | Media | Medio | Toda la suite de pruebas corre sobre PostgreSQL 18 | Corregir y publicar; mientras, revisión anterior |
| Costo inesperado | Media | Medio | Alerta de presupuesto, máximo de 3 instancias, clúster solo durante la práctica | Bajar instancias o apagar servicios |
| Memoria insuficiente en el VPS | Media | Medio | Límite por contenedor | Revisar qué sistema la usa o ampliar el plan |
| Caída de AWS | Baja | Medio | El resto de AYNI no depende de los archivos | Dirigir el tráfico del servicio de archivos a la revisión con Cloud Storage; los archivos guardados en S3 se copian después |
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
| Cloud Run (4 servicios) | Gratis hasta el límite mensual | Sin instancias mínimas y con el tráfico de una demostración | 0,00 |
| Amazon S3 | 0,023 por GB | 5 GB | 0,12 |
| Artifact Registry, Secret Manager, Scheduler, copias y tráfico | Por uso | Margen estimado por el grupo | 2,00 |
| **Total Cloud con uso de demostración** | | | **≈ 11,49** |
| Práctica de GKE | 0,10 por hora de clúster, con 74,40 de crédito mensual; los pods se cobran aparte | Unas horas y se borra | < 1,00 |

Google Cloud ofrece 300 USD de crédito a cuentas nuevas y AWS 100 USD al crearla y hasta 100 más, de modo que la demostración no debería generar cobros.

**Qué hace crecer el costo:** la base de datos, porque está siempre encendida; las instancias mínimas de Cloud Run; y el tráfico de archivos hacia afuera.

**Decisiones de optimización:**

- Cloud Run baja a cero. Antes de la exposición se fija una instancia mínima (`MINIMO=1`) para evitar el arranque en frío, y después se quita.
- La base es la más pequeña. Google no cubre este tamaño con su acuerdo de servicio, así que un colegio que pague debe pasar a `db-custom-1-3840`.
- Los esquemas comparten la misma instancia: sumar un colegio casi no aumenta el costo fijo.
- El modelo de IA se evalúa sin scikit-learn, con una imagen y una memoria pequeñas.
- El clúster de Kubernetes existe solo durante la práctica.

**Límites configurados:** 3 instancias por servicio, 4 MB por archivo en la versión Cloud y los topes de estudiantes, espacio y predicciones de cada plan.

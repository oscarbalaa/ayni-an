# Resumen ejecutivo

**Problema.** En muchos colegios la asistencia, las notas y la conducta se registran por separado. Cuando alguien junta las piezas, el bimestre ya terminó.

**Solución.** AYNI reúne esa información, estima en las semanas 3, 5 y 7 qué estudiantes están en riesgo, explica los factores y registra qué hizo el tutor.

**Módulos.** Usuarios y roles, estructura académica, matrículas, asistencia, evaluaciones y notas, incidencias y llamadas a Dirección, alertas de riesgo con IA, reportes, configuración del colegio y, en la versión Cloud, planes y suscripciones.

**Arquitectura.** Cuatro servicios en contenedores con PostgreSQL 18. La versión Cloud usa Google Cloud como nube principal y AWS para los archivos. La versión web corre completa en un VPS.

**Resultados.** Con datos sintéticos, el modelo supera al motor de reglas (PR-AUC de 0,658 frente a 0,465). La conducta y las llamadas a Dirección no mostraron una mejora demostrable.

**Estado del despliegue.**

{{estado-despliegue}}

# Requerimientos y trazabilidad

{{trazabilidad}}

# Arquitectura final

{{arquitectura}}

# Aplicación y módulos

{{modulos}}

# Microservicios y API

{{microservicios}}

{{api}}

# Datos y almacenamiento

{{datos}}

# Migración a la nube

El plan completo es un documento aparte: *Plan de migración a la nube*. Resumen:

- **Estrategia:** *replatform*. Se conserva el código y se cambian la base de datos, los archivos y la forma de desplegar.
- **Orden:** respaldo, AWS, Google Cloud, datos del colegio piloto, VPS, pruebas de aceptación y retiro del entorno anterior.
- **Cambio más grande:** de MySQL a PostgreSQL 18. Se reescribieron las consultas propias de MySQL y se volvió a pasar toda la suite de pruebas.
- **Reversión:** el entorno anterior queda encendido una semana y Cloud Run conserva las revisiones anteriores.

# Despliegue en dos plataformas

| | Google Cloud | AWS | VPS Hostinger |
|---|---|---|---|
| Papel | Nube principal | Segunda nube | Versión web completa |
| Qué ejecuta | Académico, IA, suscripciones y PostgreSQL | Archivos | Académico, IA, archivos y PostgreSQL |
| Servicios | Cloud Run, Cloud SQL, Artifact Registry, Secret Manager, Scheduler, Monitoring | Lambda, S3, ECR, CloudWatch | Docker Compose, Caddy |
| Cómo se comunica | Con AWS por HTTPS y clave interna | Solo recibe peticiones del académico | No depende de las otras dos |

**Clasificación que pide la guía:**

- **Multicloud real:** Google Cloud y AWS ejecutan partes distintas del mismo producto y se necesitan entre sí.
- **Despliegue en dos plataformas:** la versión Cloud y la versión web son dos instalaciones independientes del mismo código, que se pueden comparar.
- **Servicios auxiliares:** GitHub para el código y Gmail para los correos. No cuentan como nube.

{{evidencia-despliegue}}

{{evidencia-registro}}

{{kubernetes}}

{{evidencia-kubernetes}}

# Seguridad

{{seguridad}}

# Observabilidad

{{observabilidad}}

{{evidencia-observabilidad}}

# Pruebas funcionales y técnicas

{{pruebas}}

{{carga}}

# Costos y decisiones

{{costos}}

# Operación y recuperación

{{operacion}}

# Investigación experimental

{{investigacion}}

## Resultados

{{resultados-ia}}

## Limitaciones y amenazas a la validez

{{limitaciones}}

# Artículo científico

El manuscrito completo es un documento aparte: *Predicción explicable del riesgo académico en una plataforma multicloud para colegios*. Usa los mismos resultados de este informe.

# Conclusiones y trabajo futuro

**Logros**

1. AYNI pasó de una aplicación única a cuatro servicios sin perder lo construido en la Unidad I.
2. El mismo código atiende a un colegio en un VPS y a varios en la nube.
3. La IA forma parte del trabajo del tutor: avisa, explica, deja registro y tiene un respaldo cuando falla.
4. El modelo supera al motor de reglas con los datos sintéticos disponibles.

**Limitaciones**

1. Los datos son sintéticos: falta validar con un colegio real.
2. No se demostró que la conducta y las llamadas a Dirección mejoren la predicción.
3. Laravel 10 no recibe parches; hay que actualizarlo.
4. El pago es simulado y el quechua necesita revisión de un hablante nativo.

**Siguientes pasos**

1. Piloto con datos reales, autorizados y anonimizados.
2. PHP 8.4 y la versión vigente de Laravel.
3. Pasarela de pagos real y facturación electrónica.
4. Medir si las alertas atendidas cambian el resultado del bimestre.

# Anexos

| Anexo | Dónde está |
|---|---|
| Manual de usuario y manual técnico | Carpeta `manuales` de la entrega |
| Plan de migración | `despliegue/plan_migracion` |
| Diccionario y esquema de la base de datos | Carpeta `base-datos` |
| Contratos de API | `docs/api` del repositorio |
| Casos y resultados de pruebas | Carpeta `pruebas` |
| Repositorio | https://github.com/oscarbalaa/ayni-an |

## Declaración de autenticidad

{{declaracion}}

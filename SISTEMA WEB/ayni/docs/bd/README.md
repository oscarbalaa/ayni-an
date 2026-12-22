# Base de datos de AYNI

| Archivo | Contenido |
|---|---|
| `diagrama-er.md` | Diagrama entidad-relación por grupos de tablas (Mermaid; GitHub y VS Code lo muestran como imagen) |
| `diccionario.md` | Diccionario de datos: cada tabla con sus campos, tipos, claves, valores por defecto, descripciones y restricciones |
| `ayni_esquema.sql` | Script de creación de todas las tablas (sin datos) |
| `ayni_con_datos_demo.sql` | Script con tablas y datos de demostración, para importar con `psql` |
| `ayni_esquema_postgresql.sql` | Versión de la Unidad I convertida desde MySQL (histórica) |
| `ayni_con_datos_demo_postgresql.sql` | Igual, con datos (histórica) |

Los archivos se generan con `scripts/equipo/exportar-bd.ps1` a partir de la base real de PostgreSQL 18, así nunca quedan desactualizados respecto del código.

## Cómo está hecha

- **Fuente oficial:** las migraciones de Laravel en `backend/database/migrations`. Desde la Unidad II corren solo sobre PostgreSQL.
- **Datos por defecto:**
  - catálogos (`CatalogosSeeder`);
  - colegio de demostración con personas ficticias (`DemostracionSeeder`). Sus fechas se calculan a partir del día en que se instala, así siempre hay un bimestre en curso.
- **Reglas que la propia BD hace cumplir** (además del backend):
  - notas de 0 a 20;
  - un solo periodo en curso;
  - una matrícula por estudiante y año, en un aula de ese mismo año;
  - un solo apoderado principal;
  - una sola alerta activa por estudiante y bimestre;
  - estados válidos, fechas coherentes, etc.

## Cambios de la Unidad I (MySQL) a las Unidades II y III (PostgreSQL)

| MySQL | PostgreSQL 18 |
|---|---|
| `BIGINT UNSIGNED AUTO_INCREMENT` | `bigint` con secuencia (`bigserial`) |
| `TIMESTAMP` sin zona | `timestamp`, con la conexión fijada en `America/Lima` |
| Columna calculada con índice único | Índice único parcial (`WHERE activo`) |
| Comparación sin tildes por la intercalación | Intercalación ICU propia |
| Una base para un colegio | Un esquema por colegio en la versión Cloud (`c_<código>`) y el esquema `plataforma` |
| — | **Tablas nuevas:** `llamada_direccion` (llamadas a Dirección) y `uso_prediccion` (consumo de IA del plan) |
| — | **Columnas nuevas en `institucion`:** dirección, teléfono, correo, misión, idioma y logo |

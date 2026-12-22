**Servicio relacional: PostgreSQL 18.** El dominio es relacional (matrículas, cursos, notas) y necesita transacciones y claves foráneas. PostgreSQL aporta además los esquemas, con los que se separan los colegios, y colaciones que ignoran tildes y mayúsculas al buscar. La Unidad I usó MySQL por el hosting del curso; el cambio se describe en el plan de migración.

- **Esquema de cada colegio:** 44 tablas. Las dos nuevas son `llamada_direccion` (motivo, acuerdo, cita al apoderado) y `uso_prediccion` (predicciones usadas en el mes).
- **Esquema `plataforma`:** `plan`, `colegio`, `compra`, `invitacion`, `solicitud` y `evento`.

- El diagrama entidad-relación completo y el diccionario se generan desde la base real (`php artisan ayni:documentar-bd`), así coinciden con lo implementado.

![Modelo de datos: tablas principales y sus relaciones](diagramas/modelo-datos.png)

**Datos de demostración.** Provienen del SQL que preparó el grupo para la IEP El Señor es mi Pastor: 535 estudiantes, 24 aulas y tres años. **Son sintéticos.** El equipo agregó incidencias y llamadas a Dirección, también sintéticas, con un generador que se puede volver a ejecutar, y reemplazó los nombres de los docentes por otros ficticios.

**Archivos.** Logos, materiales y entregas van al servicio de archivos; en la base quedan el nombre, el tipo, el tamaño y la clave del objeto. En S3 cada colegio tiene su prefijo.

**Respaldo y retención:**

| Qué | Versión web (VPS) | Versión Cloud |
|---|---|---|
| Base de datos | `pg_dump` diario a las 2:15 a. m., 7 días; el respaldo se verifica al crearlo | Copia automática diaria de Cloud SQL, 7 copias, y recuperación a un momento exacto |
| Archivos | Copia comprimida junto con la base | Versiones de S3: un archivo borrado se recupera durante 30 días |
| Copia fuera del servidor | Opcional a S3 (`RESPALDO_S3`), 90 días | Cloud SQL y S3 están en proveedores distintos |
| Colegio que deja el servicio | No aplica | 40 días para renovar o exportar; avisos a los 7 días y 1 día; luego se borran su esquema y sus archivos |
| Exportación | Respaldo desde el panel | El administrador descarga sus datos cuando quiera |

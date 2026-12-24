## Procedimientos

La @t:operacion resume las órdenes que se usan para operar cada versión. Los guiones de despliegue y de actualización son los mismos: pueden repetirse sin perder datos ni claves.

Tabla (operacion): Procedimientos de operación
Anchos: 1.1,3,3.4
| Procedimiento | Versión web | Versión Cloud |
|---|---|---|
| Desplegar | Botón Deploy en Coolify; en un servidor propio, `bash despliegue/vps/instalar.sh dominio` | `bash despliegue/gcp/desplegar.sh`, con `S3_BUCKET` y `AWS_ROL_GOOGLE` en `.env.gcp` |
| Actualizar | Botón Redeploy en Coolify; en un servidor propio, `git pull` y repetir el guion | `git pull` y repetir el guion: las migraciones de cada colegio se aplican antes de publicar |
| Verificar | `/api/v1/health` y la lista de aceptación | Igual, más el panel de Cloud Monitoring |
| Respaldar | Copia del VPS desde hPanel; en un servidor propio, `respaldar.sh` | Automático; a mano, `gcloud sql backups create --instance ayni-pg` |
| Restaurar | Copia del VPS, que afecta a todos sus sistemas; en un servidor propio, `respaldar.sh restaurar respaldos/<fecha>` | `gcloud sql backups restore <id> --restore-instance ayni-pg` |
| Volver atrás | Publicar en Coolify el commit anterior | `gcloud run services update-traffic ayni --to-revisions <anterior>=100` |

## Restauración

La restauración con `respaldar.sh`, en un servidor propio, pide escribir la palabra RESTAURAR, porque reemplaza los datos actuales, y se ejecuta en una sola transacción: si algo falla, la base queda como estaba. El respaldo se comprueba en el momento de crearlo, para no descubrir que era ilegible el día en que se necesita. La prueba automática `respaldo.test.sh` recorre el ciclo completo en cada integración.

## Plan de reversión

En Cloud Run, volver a la versión anterior es inmediato, porque la revisión previa sigue disponible y solo se redirige el tráfico. Para que eso sea seguro rige una regla: las migraciones de una versión solo agregan tablas o columnas. Así, el código anterior sigue funcionando con la base nueva. Quitar una columna se pospone hasta una versión después de haber dejado de usarla.

Se decide revertir cuando ocurre alguna de estas condiciones después de publicar: la ruta de estado no responde, los errores superan el umbral de alerta durante cinco minutos o alguno de los perfiles no puede ingresar.

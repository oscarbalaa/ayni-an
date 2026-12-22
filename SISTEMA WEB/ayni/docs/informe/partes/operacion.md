| Procedimiento | Versión web (VPS) | Versión Cloud |
|---|---|---|
| **Desplegar** | `bash despliegue/vps/instalar.sh dominio` | `bash despliegue/aws/desplegar.sh` y luego `bash despliegue/gcp/desplegar.sh` |
| **Actualizar** | `git pull` y repetir el script | `git pull` y repetir el script: las migraciones de cada colegio se aplican antes de publicar la versión nueva |
| **Verificar** | `/api/v1/health` y la lista de aceptación | Igual, más el panel de Cloud Monitoring |
| **Respaldar** | Automático; a mano, `respaldar.sh` | Automático; a mano, `gcloud sql backups create --instance ayni-pg` |
| **Restaurar** | `respaldar.sh restaurar respaldos/<fecha>` | `gcloud sql backups restore <id> --restore-instance ayni-pg` |
| **Volver atrás** | `git checkout <versión anterior>` y repetir el script | `gcloud run services update-traffic ayni --to-revisions <anterior>=100`: inmediato, sin reconstruir |

**Regla para poder volver atrás:** las migraciones solo agregan tablas o columnas. Una versión anterior sigue funcionando con la base nueva. Quitar una columna se hace una versión después de dejar de usarla.

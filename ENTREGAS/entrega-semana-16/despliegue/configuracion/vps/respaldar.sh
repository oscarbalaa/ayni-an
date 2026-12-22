#!/usr/bin/env bash
# Respaldo de la versión web: base de datos y archivos. Guarda 7 días en el VPS y, si AWS CLI está
# configurado y hay RESPALDO_S3=s3://<bucket>/respaldos en .env.vps, deja una copia en AWS.
#   respaldar.sh                      crea el respaldo
#   respaldar.sh restaurar <carpeta>  reemplaza los datos actuales por los de ese respaldo
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck disable=SC1091
source .env.vps
DC=(docker compose --env-file .env.vps -f docker-compose.yml -f docker-compose.vps.yml)
if [ "${1:-}" = restaurar ]; then
    carpeta="${2:?Falta la carpeta del respaldo}"
    [ -s "$carpeta/bd.dump" ] || { echo "No hay bd.dump en $carpeta"; exit 1; }
    read -r -p 'Se reemplazarán los datos actuales. Escribe RESTAURAR para continuar: ' ok; [ "$ok" = RESTAURAR ] || exit 1
    "${DC[@]}" exec -T bd pg_restore -U "$AYNI_BD_USUARIO" -d "$AYNI_BD_NOMBRE" --clean --if-exists --no-owner --single-transaction < "$carpeta/bd.dump"
    "${DC[@]}" exec -T archivos tar -xzf - -C /datos < "$carpeta/archivos.tar.gz"
    echo 'Restaurado.'; exit 0
fi
umask 077
carpeta="respaldos/$(date '+%Y-%m-%d_%H%M%S')"; mkdir -p "$carpeta"
"${DC[@]}" exec -T bd pg_dump -U "$AYNI_BD_USUARIO" -Fc "$AYNI_BD_NOMBRE" > "$carpeta/bd.dump"
"${DC[@]}" exec -T archivos tar -czf - -C /datos . > "$carpeta/archivos.tar.gz"
# Un respaldo que no se puede leer no sirve
"${DC[@]}" exec -T bd pg_restore --list < "$carpeta/bd.dump" > /dev/null
gzip -t "$carpeta/archivos.tar.gz"
[ -z "${RESPALDO_S3:-}" ] || aws s3 cp --recursive --only-show-errors "$carpeta" "$RESPALDO_S3/$(basename "$carpeta")"
find respaldos -mindepth 1 -maxdepth 1 -type d -mtime +7 -exec rm -rf {} +
echo "$(date '+%F %T') respaldo $carpeta correcto ($(du -sh "$carpeta" | cut -f1))"

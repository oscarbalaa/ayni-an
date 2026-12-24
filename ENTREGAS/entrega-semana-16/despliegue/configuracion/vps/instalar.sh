#!/usr/bin/env bash
# Instala o actualiza la versión web de AYNI en un VPS nuevo (Ubuntu 24.04), como root:
#   git clone <repositorio> /opt/ayni && cd "/opt/ayni/SISTEMA WEB/ayni" && bash despliegue/vps/instalar.sh mi-dominio.com
# Se puede repetir: conserva las claves y los datos.
# Con S3_BUCKET=<bucket> instala la versión Cloud completa en un servidor de AWS (despliegue/aws/servidor.yaml).
set -euo pipefail
cd "$(dirname "$0")/../.."
[ "$(id -u)" = 0 ] || { echo 'Ejecuta como root.'; exit 1; }
paso() { printf '\n\033[36m>> %s\033[0m\n' "$*"; }
aleatorio() { openssl rand -hex "$1"; }
DC=(docker compose --env-file .env.vps -f docker-compose.yml)
imagenes=(ia archivos app); colegio=()
if [ -n "${S3_BUCKET:-}" ] || grep -qs '^S3_BUCKET=' .env.vps; then
    DC+=(-f docker-compose.nube.yml -f docker-compose.vps.yml -f despliegue/aws/compose.yml)
    imagenes+=(suscripciones); colegio=(--colegio=demo)
else
    DC+=(-f docker-compose.vps.yml)
fi

paso 'Docker, cortafuegos y memoria de intercambio'
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh
if command -v ufw >/dev/null; then ufw allow OpenSSH; ufw allow 80/tcp; ufw allow 443/tcp; ufw --force enable; fi
if [ ! -f /swapfile ]; then fallocate -l 2G /swapfile; chmod 600 /swapfile; mkswap /swapfile; swapon /swapfile; echo '/swapfile none swap sw 0 0' >> /etc/fstab; fi

if [ ! -f .env.vps ]; then
    dominio="${1:?Uso: instalar.sh <dominio>}"
    paso 'Configuración (.env.vps)'
    panel="$(aleatorio 8)"; piloto="Ayni#$(aleatorio 4)"
    hash="$(docker run --rm caddy:2-alpine caddy hash-password --plaintext "$panel")"
    umask 077
    cat > .env.vps <<FIN
AYNI_DOMINIO=$dominio
AYNI_APP_KEY=base64:$(openssl rand -base64 32)
AYNI_CLAVE_INTERNA=$(aleatorio 20)
AYNI_BD_NOMBRE=ayni
AYNI_BD_USUARIO=ayni
AYNI_BD_CLAVE=$(aleatorio 16)
BD_PANEL_USUARIO=docente
BD_PANEL_HASH='$hash'
CORREO_HOST=smtp.gmail.com
CORREO_USUARIO=
CORREO_CLAVE=
${S3_BUCKET:+S3_BUCKET=$S3_BUCKET}
FIN
    cat > ACCESOS_VPS.txt <<FIN
Sistema ........ https://$dominio   (contraseña inicial de todas las cuentas: $piloto)
Base de datos .. https://$dominio/bd/   usuario docente, contraseña $panel
  Dentro: motor PostgreSQL, servidor bd, usuario y contraseña de .env.vps (AYNI_BD_USUARIO y AYNI_BD_CLAVE)
FIN
fi

paso 'Imágenes y servicios'
"${DC[@]}" build "${imagenes[@]}"
"${DC[@]}" up -d --wait

paso 'Datos'
"${DC[@]}" exec -T -u www-data app php backend/artisan ayni:cargar-colegio "${colegio[@]}" ${piloto:+--clave="$piloto"}

paso 'Respaldo diario (02:15)'
ruta="$PWD"
printf '15 2 * * * root bash "%s/despliegue/vps/respaldar.sh" >> /var/log/ayni-respaldo.log 2>&1\n' "$ruta" > /etc/cron.d/ayni-respaldo
if [ ${#colegio[@]} -gt 0 ]; then
    # Vencimientos de los planes; en Google Cloud lo hace Cloud Scheduler
    cat > /etc/cron.d/ayni-planes <<'FIN'
10 0 * * * root docker exec ayni-suscripciones-1 python -c "import os,urllib.request as u; u.urlopen(u.Request('http://127.0.0.1:8080/v1/tareas/diarias', method='POST', headers={'X-Ayni-Clave': os.environ['AYNI_CLAVE_INTERNA']}))" >> /var/log/ayni-planes.log 2>&1
FIN
fi

paso 'Verificación'
# shellcheck disable=SC1091
source .env.vps
curl -fsS --retry 10 --retry-delay 6 --retry-all-errors "https://$AYNI_DOMINIO/api/v1/health"; echo
[ ! -f ACCESOS_VPS.txt ] || echo "Accesos en $ruta/ACCESOS_VPS.txt"

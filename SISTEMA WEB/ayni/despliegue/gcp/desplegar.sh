#!/usr/bin/env bash
# Publica la versión Cloud de AYNI en Google Cloud. Se ejecuta en Cloud Shell, desde "SISTEMA WEB/ayni":
#   cp despliegue/gcp/config.ejemplo .env.gcp   # y se completa
#   bash despliegue/gcp/desplegar.sh            # se puede repetir: crea lo que falta y actualiza lo demás
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -f .env.gcp ] || { echo 'Falta .env.gcp (copia despliegue/gcp/config.ejemplo).'; exit 1; }
# shellcheck disable=SC1091
source .env.gcp
: "${PROYECTO:?}" "${REGION:?}" "${CLAVE_INTERNA:?}"

paso() { printf '\n\033[36m>> %s\033[0m\n' "$*"; }
existe() { "$@" >/dev/null 2>&1; }
G=(gcloud --quiet --project "$PROYECTO")

NUMERO="$("${G[@]}" projects describe "$PROYECTO" --format='value(projectNumber)')"
REPO="$REGION-docker.pkg.dev/$PROYECTO/ayni"
VERSION="${VERSION:-$(git rev-parse --short HEAD)}"
url() { echo "https://$1-$NUMERO.$REGION.run.app"; }
INSTANCIA="$PROYECTO:$REGION:ayni-pg"
# Multicloud: con AWS_ROL_GOOGLE y S3_BUCKET, el servicio de archivos guarda en Amazon S3. Sin ellos, en Cloud Storage.
PROPIOS=''; [ -n "${ARCHIVOS_URL:-}" ] || { PROPIOS=1; ARCHIVOS_URL="$(url ayni-archivos)"; }

paso 'APIs'
"${G[@]}" services enable run.googleapis.com sqladmin.googleapis.com artifactregistry.googleapis.com \
    cloudbuild.googleapis.com compute.googleapis.com secretmanager.googleapis.com cloudscheduler.googleapis.com monitoring.googleapis.com
# Los proyectos nuevos ya no dan permisos a la cuenta con la que Cloud Build construye
"${G[@]}" projects add-iam-policy-binding "$PROYECTO" --member "serviceAccount:$NUMERO-compute@developer.gserviceaccount.com" \
    --role roles/cloudbuild.builds.builder --condition None >/dev/null

paso 'Artifact Registry e imágenes'
existe "${G[@]}" artifacts repositories describe ayni --location "$REGION" \
    || "${G[@]}" artifacts repositories create ayni --location "$REGION" --repository-format docker --description 'Imágenes de AYNI'
"${G[@]}" builds submit . --config despliegue/gcp/cloudbuild.yaml --substitutions "_REPO=$REPO,_VERSION=$VERSION"

paso 'Secretos'
secreto() { # nombre valor: solo crea una versión si el valor cambió
    existe "${G[@]}" secrets describe "$1" || "${G[@]}" secrets create "$1" --replication-policy automatic
    [ "$("${G[@]}" secrets versions access latest --secret "$1" 2>/dev/null || true)" = "$2" ] \
        || printf %s "$2" | "${G[@]}" secrets versions add "$1" --data-file=-
}
leer() { "${G[@]}" secrets versions access latest --secret "$1" 2>/dev/null || true; }
CLAVE_BD="$(leer ayni-bd-clave)"; CLAVE_BD="${CLAVE_BD:-$(openssl rand -hex 20)}"
APP_KEY="$(leer ayni-app-key)"; APP_KEY="${APP_KEY:-base64:$(openssl rand -base64 32)}"
secreto ayni-bd-clave "$CLAVE_BD"
secreto ayni-app-key "$APP_KEY"
secreto ayni-clave-interna "$CLAVE_INTERNA"
secreto ayni-correo-clave "${CORREO_CLAVE:-sin-correo}"
secreto ayni-bd-url "postgresql://ayni:$CLAVE_BD@/ayni?host=/cloudsql/$INSTANCIA"

paso 'Cloud SQL (PostgreSQL 18)'
if ! existe "${G[@]}" sql instances describe ayni-pg; then
    "${G[@]}" sql instances create ayni-pg --database-version POSTGRES_18 --edition ENTERPRISE \
        --tier "${NIVEL_BD:-db-f1-micro}" --region "$REGION" --storage-size 10 --storage-type SSD \
        --backup-start-time 07:00 --retained-backups-count 7 --enable-point-in-time-recovery \
        --database-flags timezone=America/Lima,random_page_cost=1.1 --deletion-protection
fi
existe "${G[@]}" sql databases describe ayni --instance ayni-pg || "${G[@]}" sql databases create ayni --instance ayni-pg
"${G[@]}" sql users list --instance ayni-pg --format='value(name)' | grep -x ayni >/dev/null \
    || "${G[@]}" sql users create ayni --instance ayni-pg --password "$CLAVE_BD"

paso 'Cuentas de servicio (cada servicio con lo mínimo)'
for c in academico ia suscripciones archivos tareas; do
    correo="ayni-$c@$PROYECTO.iam.gserviceaccount.com"
    existe "${G[@]}" iam service-accounts describe "$correo" || "${G[@]}" iam service-accounts create "ayni-$c" --display-name "AYNI $c"
done
sa() { echo "serviceAccount:ayni-$1@$PROYECTO.iam.gserviceaccount.com"; }
dar_secreto() { "${G[@]}" secrets add-iam-policy-binding "$2" --member "$(sa "$1")" --role roles/secretmanager.secretAccessor >/dev/null; }
for c in academico suscripciones; do
    "${G[@]}" projects add-iam-policy-binding "$PROYECTO" --member "$(sa "$c")" --role roles/cloudsql.client --condition None >/dev/null
    dar_secreto "$c" ayni-correo-clave
done
for c in academico ia suscripciones archivos; do dar_secreto "$c" ayni-clave-interna; done
dar_secreto academico ayni-app-key
dar_secreto academico ayni-bd-clave
dar_secreto suscripciones ayni-bd-url

paso 'Cloud Run'
desplegar() { # servicio imagen opciones...
    local s="$1" i="$2"; shift 2
    "${G[@]}" run deploy "$s" --image "$REPO/$i:$VERSION" --region "$REGION" --max-instances 3 "$@"
}
CORREO="MAIL_HOST=${CORREO_HOST:-smtp.gmail.com},MAIL_PORT=587,MAIL_USERNAME=${CORREO_USUARIO:-}"
desplegar ayni-ia ia --port 8080 --memory 512Mi --no-allow-unauthenticated --service-account "ayni-ia@$PROYECTO.iam.gserviceaccount.com" \
    --set-secrets AYNI_CLAVE_INTERNA=ayni-clave-interna:latest
desplegar ayni-suscripciones suscripciones --port 8080 --memory 512Mi --no-allow-unauthenticated --service-account "ayni-suscripciones@$PROYECTO.iam.gserviceaccount.com" \
    --add-cloudsql-instances "$INSTANCIA" \
    --set-env-vars "AYNI_URL_PUBLICA=$(url ayni),AYNI_URL_ACADEMICO=$(url ayni),AYNI_PAGO_SIMULADO=1,AYNI_CORREO_APROBACION=${CORREO_APROBACION:-},MAIL_FROM=${CORREO_REMITENTE:-${CORREO_USUARIO:-no-responder@ayni.example}},AWS_ROL_GOOGLE=${AWS_ROL_CORREO:-},AWS_DEFAULT_REGION=us-east-1,$CORREO" \
    --set-secrets AYNI_CLAVE_INTERNA=ayni-clave-interna:latest,DATABASE_URL=ayni-bd-url:latest,MAIL_PASSWORD=ayni-correo-clave:latest

ENTORNO="APP_NAME=AYNI,APP_ENV=production,APP_DEBUG=false,APP_URL=$(url ayni),LOG_CHANNEL=stderr,LOG_LEVEL=info"
ENTORNO+=",AYNI_MODO=cloud,AYNI_COLEGIO_DIRECTO=${COLEGIO_DIRECTO:-},AYNI_URL_IA=$(url ayni-ia),AYNI_URL_SUSCRIPCIONES=$(url ayni-suscripciones),AYNI_URL_ARCHIVOS=$ARCHIVOS_URL"
ENTORNO+=",AYNI_ARCHIVO_MAX_MB=4,AYNI_PROXIES_CONFIABLES=REMOTE_ADDR"
ENTORNO+=",DB_CONNECTION=pgsql,DB_HOST=/cloudsql/$INSTANCIA,DB_PORT=5432,DB_DATABASE=ayni,DB_USERNAME=ayni,DB_SCHEMA=public"
ENTORNO+=",MAIL_MAILER=smtp,MAIL_ENCRYPTION=tls,MAIL_FROM_ADDRESS=${CORREO_USUARIO:-no-responder@ayni.example},MAIL_FROM_NAME=AYNI,$CORREO"
SECRETOS="APP_KEY=ayni-app-key:latest,DB_PASSWORD=ayni-bd-clave:latest,AYNI_CLAVE_INTERNA=ayni-clave-interna:latest,MAIL_PASSWORD=ayni-correo-clave:latest"
ACADEMICO=(--service-account "ayni-academico@$PROYECTO.iam.gserviceaccount.com" --set-env-vars "$ENTORNO" --set-secrets "$SECRETOS")
internos=(ayni-ia ayni-suscripciones)
if [ -n "$PROPIOS" ]; then
    if [ -n "${AWS_ROL_GOOGLE:-}" ]; then
        desplegar ayni-archivos archivos --port 8080 --memory 512Mi --no-allow-unauthenticated --service-account "ayni-archivos@$PROYECTO.iam.gserviceaccount.com" \
            --clear-volumes --clear-volume-mounts \
            --set-env-vars "S3_BUCKET=${S3_BUCKET:?},AWS_ROL_GOOGLE=$AWS_ROL_GOOGLE,AWS_DEFAULT_REGION=us-east-1,AYNI_ARCHIVO_MAX_MB=4" \
            --set-secrets AYNI_CLAVE_INTERNA=ayni-clave-interna:latest
    else
        cubo="$PROYECTO-ayni-archivos"
        existe "${G[@]}" storage buckets describe "gs://$cubo" \
            || "${G[@]}" storage buckets create "gs://$cubo" --location "$REGION" --uniform-bucket-level-access --public-access-prevention
        "${G[@]}" storage buckets add-iam-policy-binding "gs://$cubo" --member "$(sa archivos)" --role roles/storage.objectUser >/dev/null
        desplegar ayni-archivos archivos --port 8080 --memory 512Mi --no-allow-unauthenticated --service-account "ayni-archivos@$PROYECTO.iam.gserviceaccount.com" \
            --execution-environment gen2 --clear-volumes --clear-volume-mounts \
            --add-volume "name=datos,type=cloud-storage,bucket=$cubo,mount-options=uid=10001;gid=10001" --add-volume-mount volume=datos,mount-path=/datos \
            --set-env-vars AYNI_CARPETA_ARCHIVOS=/datos,AYNI_ARCHIVO_MAX_MB=4 --set-secrets AYNI_CLAVE_INTERNA=ayni-clave-interna:latest
    fi
    internos+=(ayni-archivos)
fi
for s in "${internos[@]}"; do
    "${G[@]}" run services add-iam-policy-binding "$s" --region "$REGION" --member "$(sa academico)" --role roles/run.invoker >/dev/null
done

trabajo() { # nombre argumentos-de-artisan: tarea única con la misma imagen
    "${G[@]}" run jobs deploy "$1" --image "$REPO/academico:$VERSION" --region "$REGION" --max-retries 0 --task-timeout 60m \
        --set-cloudsql-instances "$INSTANCIA" "${ACADEMICO[@]}" --command php --args "backend/artisan,$2" --execute-now --wait
}
paso 'Migraciones de cada colegio'
trabajo ayni-migrar ayni:migrar-colegios
desplegar ayni academico --port 80 --memory 512Mi --concurrency 40 --min-instances "${MINIMO:-0}" --allow-unauthenticated \
    --add-cloudsql-instances "$INSTANCIA" "${ACADEMICO[@]}"

if [ -n "${CLAVE_PILOTO:-}" ]; then
    paso 'Colegio de demostración (datos sintéticos)'
    trabajo ayni-piloto "ayni:cargar-colegio,--colegio=demo,--clave=$CLAVE_PILOTO,--correo=${CORREO_USUARIO:-direccion@colegio.example}"
    if [ -n "${COLEGIO_DIRECTO:-}" ]; then
        trabajo ayni-piloto "ayni:cargar-colegio,--colegio=$COLEGIO_DIRECTO,--nombre=${COLEGIO_DIRECTO_NOMBRE:?},--clave=$CLAVE_PILOTO"
    fi
fi

paso 'Tarea diaria (Cloud Scheduler)'
"${G[@]}" run services add-iam-policy-binding ayni-suscripciones --region "$REGION" --member "$(sa tareas)" --role roles/run.invoker >/dev/null
accion=create; ! existe "${G[@]}" scheduler jobs describe ayni-diaria --location "$REGION" || accion=update
encabezados=--headers; [ "$accion" = create ] || encabezados=--update-headers
"${G[@]}" scheduler jobs "$accion" http ayni-diaria --location "$REGION" --schedule '10 0 * * *' --time-zone America/Lima \
    --uri "$(url ayni-suscripciones)/v1/tareas/diarias" --http-method POST "$encabezados" "X-Ayni-Clave=$CLAVE_INTERNA" \
    --oidc-service-account-email "ayni-tareas@$PROYECTO.iam.gserviceaccount.com" --oidc-token-audience "$(url ayni-suscripciones)" >/dev/null # la salida incluye la clave

paso 'Panel y alertas (Cloud Monitoring)'
bash despliegue/observabilidad/gcp.sh "$PROYECTO" "$REGION" "ayni-$NUMERO.$REGION.run.app" "${CORREO_ALERTAS:-}"

paso 'Verificación'
curl -fsS "$(url ayni)/api/v1/health"; echo
echo "AYNI Cloud: $(url ayni)"

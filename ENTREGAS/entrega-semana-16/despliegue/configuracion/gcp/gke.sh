#!/usr/bin/env bash
# Práctica de Kubernetes: AYNI en un clúster GKE Autopilot con las imágenes de Artifact Registry.
#   bash despliegue/gcp/gke.sh crear | borrar
# El clúster cobra mientras existe: bórralo al terminar la práctica.
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck disable=SC1091
source .env.gcp
G=(gcloud --quiet --project "$PROYECTO")
case "${1:-}" in
crear)
    VERSION="${VERSION:-$(git rev-parse --short HEAD)}"
    "${G[@]}" services enable container.googleapis.com
    "${G[@]}" container clusters describe ayni --region "$REGION" >/dev/null 2>&1 \
        || "${G[@]}" container clusters create-auto ayni --region "$REGION"
    "${G[@]}" container clusters get-credentials ayni --region "$REGION"
    kubectl apply -f despliegue/k8s/espacio.yaml
    kubectl -n ayni get secret ayni >/dev/null 2>&1 || {
        bd="$(openssl rand -hex 16)"
        kubectl -n ayni create secret generic ayni --from-literal=POSTGRES_PASSWORD="$bd" --from-literal=DB_PASSWORD="$bd" \
            --from-literal=APP_KEY="base64:$(openssl rand -base64 32)" --from-literal=AYNI_CLAVE_INTERNA="$(openssl rand -hex 20)" \
            --from-literal=DATABASE_URL="postgresql://ayni:$bd@bd:5432/ayni"
    }
    repo="$REGION-docker.pkg.dev/$PROYECTO/ayni"
    kubectl kustomize despliegue/k8s | sed -E "s#image: ayni-(academico|ia|archivos|suscripciones):local#image: $repo/\1:$VERSION#" | kubectl apply -f -
    for d in ia archivos suscripciones academico; do kubectl -n ayni rollout status "deployment/$d" --timeout 10m; done
    kubectl -n ayni get pods,deployments,services,hpa -o wide
    ;;
borrar) "${G[@]}" container clusters delete ayni --region "$REGION" ;;
*) echo 'Uso: gke.sh crear | borrar'; exit 1 ;;
esac

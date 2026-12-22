#!/usr/bin/env bash
# Practica de Kubernetes sin cuenta de nube: k3s dentro de Docker con las mismas imágenes y manifiestos.
#   bash despliegue/k8s/local.sh crear | borrar     (necesita unos 2 GB de RAM libres)
set -euo pipefail
cd "$(dirname "$0")/../.."
export MSYS_NO_PATHCONV=1
K() { docker exec -i ayni-k3s kubectl "$@"; }
aleatorio() { head -c "$1" /dev/urandom | od -An -tx1 | tr -d ' \n'; }
case "${1:-}" in
crear)
    docker run -d --name ayni-k3s --privileged --tmpfs /run --tmpfs /var/run -p 127.0.0.1:8088:80 \
        rancher/k3s:v1.34.1-k3s1 server --disable traefik --disable metrics-server --node-name ayni >/dev/null
    until K get nodes 2>/dev/null | grep ' Ready' >/dev/null; do sleep 2; done
    docker tag ayni-app:local ayni-academico:local
    for i in academico ia archivos suscripciones; do
        docker save "ayni-$i:local" | docker exec -i ayni-k3s ctr -n k8s.io images import - >/dev/null
        echo "imagen $i importada"
    done
    docker cp despliegue/k8s ayni-k3s:/k8s >/dev/null
    K apply -f /k8s/espacio.yaml
    bd="$(aleatorio 16)"
    K -n ayni create secret generic ayni --from-literal=POSTGRES_PASSWORD="$bd" --from-literal=DB_PASSWORD="$bd" \
        --from-literal=APP_KEY="base64:$(head -c 32 /dev/urandom | base64)" --from-literal=AYNI_CLAVE_INTERNA="$(aleatorio 20)" \
        --from-literal=DATABASE_URL="postgresql://ayni:$bd@bd:5432/ayni"
    K apply -k /k8s
    for d in statefulset/bd deployment/ia deployment/archivos deployment/suscripciones deployment/academico; do
        K -n ayni rollout status "$d" --timeout 5m
    done
    K -n ayni get pods,deployments,services,hpa -o wide
    ;;
borrar) docker rm -fv ayni-k3s ;;
*) echo 'Uso: local.sh crear | borrar'; exit 1 ;;
esac

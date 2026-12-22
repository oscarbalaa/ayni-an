#!/usr/bin/env bash
# Publica el servicio de archivos en AWS (Lambda + S3). Se ejecuta en AWS CloudShell, desde "SISTEMA WEB/ayni":
#   bash despliegue/aws/desplegar.sh
# Al terminar imprime ARCHIVOS_URL y CLAVE_INTERNA para el .env.gcp.
set -euo pipefail
cd "$(dirname "$0")/../.."
export AWS_REGION="${AWS_REGION:-us-east-1}"
VERSION="${VERSION:-$(git rev-parse --short HEAD)}"
CUENTA="$(aws sts get-caller-identity --query Account --output text)"
REGISTRO="$CUENTA.dkr.ecr.$AWS_REGION.amazonaws.com"

aws ecr describe-repositories --repository-names ayni/archivos >/dev/null 2>&1 \
    || aws ecr create-repository --repository-name ayni/archivos --image-scanning-configuration scanOnPush=true >/dev/null
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRO"
# Lambda no acepta índices con procedencia: se sube una sola imagen amd64
docker buildx build --platform linux/amd64 --provenance=false --push -f servicios/archivos/Dockerfile -t "$REGISTRO/ayni/archivos:$VERSION" servicios
DIGEST="$(aws ecr describe-images --repository-name ayni/archivos --image-ids imageTag="$VERSION" --query 'imageDetails[0].imageDigest' --output text)"

parametros=("Imagen=$REGISTRO/ayni/archivos@$DIGEST")
CLAVE=''
if ! aws cloudformation describe-stacks --stack-name ayni-archivos >/dev/null 2>&1; then
    CLAVE="${CLAVE_INTERNA:-$(openssl rand -hex 24)}"
    parametros+=("ClaveInterna=$CLAVE")
fi
aws cloudformation deploy --stack-name ayni-archivos --template-file despliegue/aws/plantilla.yaml \
    --capabilities CAPABILITY_IAM --no-fail-on-empty-changeset --parameter-overrides "${parametros[@]}"

salida() { aws cloudformation describe-stacks --stack-name ayni-archivos --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text; }
URL="$(salida Url)"
curl -fsS "${URL}salud"; echo
echo "Bucket: $(salida Bucket)"
echo "ARCHIVOS_URL=${URL%/}"
[ -z "$CLAVE" ] || echo "CLAVE_INTERNA=$CLAVE"

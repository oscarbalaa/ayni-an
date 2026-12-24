#!/usr/bin/env bash
# Panel, sonda de disponibilidad y alertas en Cloud Monitoring. Lo llama despliegue/gcp/desplegar.sh.
#   gcp.sh <proyecto> <región> <dominio> [correo de alertas]
set -euo pipefail
cd "$(dirname "$0")"
PROYECTO="$1"; DOMINIO="$3"; CORREO="${4:-}"
G=(gcloud --quiet --project "$PROYECTO")
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# Métricas de la IA a partir del registro: solo totales por nivel
metrica() { # nombre campo descripción
    cat > "$tmp/m.yaml" <<FIN
description: $3
filter: resource.type="cloud_run_revision" AND resource.labels.service_name="ayni-ia" AND jsonPayload.message="predicciones"
valueExtractor: EXTRACT(jsonPayload.$2)
metricDescriptor: { metricKind: DELTA, valueType: DISTRIBUTION }
bucketOptions: { exponentialBuckets: { numFiniteBuckets: 12, growthFactor: 2, scale: 1 } }
FIN
    "${G[@]}" logging metrics describe "$1" >/dev/null 2>&1 || "${G[@]}" logging metrics create "$1" --config-from-file "$tmp/m.yaml"
}
metrica ayni_ia_total total 'Estudiantes evaluados por la IA'
metrica ayni_ia_alto alto 'Estudiantes en riesgo alto'

[ -n "$("${G[@]}" monitoring dashboards list --filter 'displayName="AYNI Cloud"' --format 'value(name)')" ] \
    || "${G[@]}" monitoring dashboards create --config-from-file panel-gcp.json
[ -n "$("${G[@]}" monitoring uptime list-configs --filter 'displayName="AYNI disponible"' --format 'value(name)')" ] \
    || "${G[@]}" monitoring uptime create 'AYNI disponible' --resource-type uptime-url --resource-labels "host=$DOMINIO,project_id=$PROYECTO" --protocol https --path /api/v1/health --period 5

canal=''
if [ -n "$CORREO" ]; then
    canal="$("${G[@]}" beta monitoring channels list --filter 'displayName="Equipo AYNI"' --format 'value(name)')"
    [ -n "$canal" ] || canal="$("${G[@]}" beta monitoring channels create --display-name 'Equipo AYNI' --type email --channel-labels "email_address=$CORREO" --format 'value(name)')"
fi
politica() { # nombre filtro comparación umbral alineador reductor duración
    [ -z "$("${G[@]}" monitoring policies list --filter "displayName=\"$1\"" --format 'value(name)')" ] || return 0
    cat > "$tmp/p.json" <<FIN
{ "displayName": "$1", "combiner": "OR", "notificationChannels": [${canal:+\"$canal\"}],
  "conditions": [{ "displayName": "$1", "conditionThreshold": { "filter": "$2", "comparison": "$3", "thresholdValue": $4, "duration": "$7",
    "aggregations": [{ "alignmentPeriod": "300s", "perSeriesAligner": "$5", "crossSeriesReducer": "$6" }] } }] }
FIN
    "${G[@]}" monitoring policies create --policy-from-file "$tmp/p.json"
}
run='resource.type = \"cloud_run_revision\" AND '
politica 'AYNI no responde' 'resource.type = \"uptime_url\" AND metric.type = \"monitoring.googleapis.com/uptime_check/check_passed\"' COMPARISON_LT 0.5 ALIGN_FRACTION_TRUE REDUCE_MEAN 300s
politica 'AYNI con errores 5xx' "${run}metric.type = \\\"run.googleapis.com/request_count\\\" AND metric.labels.response_code_class = \\\"5xx\\\"" COMPARISON_GT 0.05 ALIGN_RATE REDUCE_SUM 0s
politica 'AYNI lento (p95 mayor de 3 s)' "${run}metric.type = \\\"run.googleapis.com/request_latencies\\\"" COMPARISON_GT 3000 ALIGN_PERCENTILE_95 REDUCE_MAX 300s

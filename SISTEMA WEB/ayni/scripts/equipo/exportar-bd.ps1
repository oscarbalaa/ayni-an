# Exporta la base de datos local (PostgreSQL) a docs/bd: script .sql (estructura y con datos),
# diccionario de datos y diagrama ER. Requiere AYNI encendido.
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location -LiteralPath $raiz
$destino = Join-Path $raiz 'docs\bd'
New-Item -ItemType Directory -Force -Path $destino | Out-Null

# Dentro del contenedor: asi PowerShell no cambia la codificacion ni los saltos de linea
& docker compose exec -T bd sh -c 'pg_dump -U "$POSTGRES_USER" --no-owner --no-privileges --schema-only "$POSTGRES_DB" > /tmp/ayni_esquema.sql && pg_dump -U "$POSTGRES_USER" --no-owner --no-privileges "$POSTGRES_DB" > /tmp/ayni_con_datos_demo.sql' | Out-Host
if ($LASTEXITCODE -ne 0) { Write-Host 'No se pudo exportar. AYNI esta encendido?' -ForegroundColor Red; exit 1 }
& docker compose cp bd:/tmp/ayni_esquema.sql (Join-Path $destino 'ayni_esquema.sql') | Out-Host
& docker compose cp bd:/tmp/ayni_con_datos_demo.sql (Join-Path $destino 'ayni_con_datos_demo.sql') | Out-Host

& docker compose exec -T app php backend/artisan ayni:documentar-bd --salida=/tmp/bd | Out-Host
foreach ($archivo in 'diccionario.md', 'diagrama-er.md') { & docker compose cp "app:/tmp/bd/$archivo" (Join-Path $destino $archivo) | Out-Host }

Write-Host 'Exportado en docs\bd: ayni_esquema.sql, ayni_con_datos_demo.sql, diccionario.md y diagrama-er.md' -ForegroundColor Green

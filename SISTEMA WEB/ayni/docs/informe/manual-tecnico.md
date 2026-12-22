# Para quién es

Para quien instala, mantiene o modifica AYNI. Supone conocimientos básicos de Docker, Git y la línea de comandos. El uso del sistema está en el manual de usuario.

# Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| `backend/` | Servicio académico: Laravel 10. La lógica está en `app/Servicios`, la validación en `app/Http/Requests` |
| `frontend/` | Aplicación React. Una carpeta por módulo en `src/paginas` |
| `servicios/` | Microservicios en Python: `ia`, `archivos`, `suscripciones` y lo común |
| `despliegue/` | `gcp`, `aws`, `vps`, `k8s` y `observabilidad` |
| `docker/` | Imagen del servicio académico y arranque de PostgreSQL |
| `e2e/` | Pruebas de punta a punta con Playwright y generación de documentos |
| `docs/` | Requisitos, validaciones, base de datos, API, seguridad e informes |
| `1. INICIO/` | Panel para instalar y usar AYNI en Windows o Linux |

# Arquitectura

{{arquitectura}}

# Microservicios

{{microservicios}}

# Contenedores y configuración

{{contenedores}}

# API

{{api}}

# Base de datos y respaldo

{{datos}}

# Componente de IA

{{ia}}

**Volver a entrenar:**

```bash
cd servicios
pip install -r ia/entrenamiento/requirements.txt
python ia/entrenamiento/entrenar.py       # escribe ia/app/modelo.json y ia/entrenamiento/resultados
```

Después se vuelve a construir la imagen de IA. El servicio académico registra la versión nueva al recibir la primera predicción.

# Despliegue

La instalación paso a paso está en `docs/manual/instalacion.md`, secciones 9 y 10.

{{operacion}}

# Kubernetes

{{kubernetes}}

# Observabilidad

{{observabilidad}}

# Seguridad

{{seguridad}}

# Pruebas

| Qué | Comando |
|---|---|
| Todo | Panel, opción 10 |
| Servicio académico (Pest) | `docker compose --profile pruebas run --rm pruebas-backend` |
| Microservicios (pytest) | `docker compose --profile pruebas run --rm pruebas-servicios` |
| Pantallas (Vitest) | `docker compose --profile pruebas run --rm pruebas-frontend` |
| Punta a punta (Playwright) | `docker compose --profile pruebas run --rm pruebas-e2e` |
| Rendimiento | `python scripts/pruebas/carga.py http://localhost:5173` |

# Problemas frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| `app` no termina de encender | `bd`, `ia` o `archivos` no están sanos | `docker compose ps` y `docker compose logs <servicio>` |
| Las alertas dicen "Motor de reglas" | La IA no responde o la clave interna no coincide | Revisar `AYNI_URL_IA` y `AYNI_CLAVE_INTERNA` en los dos servicios |
| 422 "falta el colegio" en la versión Cloud | La petición no trae `X-Colegio` | Entrar con el código del colegio o con `?colegio=<código>` |
| 401 en la URL de Lambda | Clave interna distinta | Usar la misma `CLAVE_INTERNA` en AWS y en `.env.gcp` |
| La primera visita del día tarda | Arranque en frío de Cloud Run | `MINIMO=1` en `.env.gcp` y repetir el despliegue |
| No llegan correos | Faltan los datos de correo | Usar una contraseña de aplicación de Gmail, no la normal |

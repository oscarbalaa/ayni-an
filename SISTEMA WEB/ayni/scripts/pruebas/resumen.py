"""Pasa los resultados de reportes/ a los informes: partes pruebas.md y carga.md, y resultados.json de la exposición.

    python scripts/pruebas/resumen.py

Los números de los documentos salen de la última corrida: no se escriben a mano.
"""

import json
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
ACTUAL, PARTES = RAIZ / "reportes/actual", RAIZ / "docs/informe/partes"
SUITES = [
    ("API, validaciones y reglas (Pest)", ["backend"], "Servicio académico con PostgreSQL"),
    ("Microservicios (pytest)", ["servicio-ia", "servicio-archivos", "servicio-suscripciones"], "IA, archivos y suscripciones"),
    ("Componentes (Vitest)", ["frontend"], "Pantallas y validaciones de React"),
    ("De punta a punta, versión web (Playwright)", ["e2e"], "Navegador de PC y de celular"),
    ("De punta a punta, versión Cloud (Playwright)", ["e2e-nube"], "Planes, compra simulada, correo y activación"),
    ("Panel de control (Pester)", ["panel"], "Encendido, reportes y credenciales"),
]


def contar(nombre):
    raiz = ET.parse(ACTUAL / f"{nombre}.xml").getroot()
    casos = [(c.find("failure") is not None or c.find("error") is not None, c.find("skipped") is not None) for c in raiz.iter("testcase")]
    # Pester 3 escribe NUnit: <test-case success="True">
    casos += [(c.get("success") == "False", c.get("executed") == "False") for c in raiz.iter("test-case")]
    fallas, omitidas = sum(f for f, _ in casos), sum(o for _, o in casos)
    return len(casos) - fallas - omitidas, fallas, omitidas


def es(n, decimales=0):
    return f"{n:,.{decimales}f}".replace(",", " ").replace(".", ",")


filas = [(t, d, *map(sum, zip(*map(contar, a)))) for t, a, d in SUITES]
bien, mal, omitidas = (sum(f[i] for f in filas) for i in (2, 3, 4))
fecha = datetime.fromtimestamp(max(p.stat().st_mtime for p in ACTUAL.glob("*.xml"))).strftime("%d/%m/%Y")
(PARTES / "pruebas.md").write_text(
    f"""Resultado de la última corrida completa ({fecha}), en los contenedores de prueba del repositorio:

| Conjunto | Qué comprueba | Aprobadas | Fallidas | Omitidas |
|---|---|---|---|---|
"""
    + "".join(f"| {t} | {d} | {es(b)} | {m} | {o} |\n" for t, d, b, m, o in filas)
    + f"""| **Total** | | **{es(bien)}** | **{mal}** | **{omitidas}** |

Las omitidas son casos que cambian datos y solo se ejecutan en la vista de PC, para no repetir el mismo cambio desde el celular. Además, `respaldo.test.sh` crea un respaldo, cambia la base, la restaura y comprueba que queda como estaba.

**Cómo se repiten:** opción 10 del panel (`1. INICIO/AYNI.bat` o `AYNI.sh`), o en GitHub Actions con cada cambio. La relación entre requisitos y pruebas está en `docs/trazabilidad.md`.

**Integración entre servicios.** El flujo principal se probó con los servicios reales y también cuando uno falta:

| Caso | Resultado esperado | Resultado obtenido |
|---|---|---|
| Registrar una llamada a Dirección y recalcular el riesgo | El académico consulta a la IA y guarda la versión del modelo | Aprobado |
| Detener el servicio de IA y recalcular | Responde 200, usa las reglas y lo deja en el registro | Aprobado |
| Comprar un plan y activar el acceso | Suscripciones crea el colegio en el académico y envía el correo | Aprobado |
| Usar el token de un colegio en otro | 401 | Aprobado |
| Repetir el enlace de activación | Se rechaza: es de un solo uso | Aprobado |

Ejemplos de petición y respuesta, tomados del sistema en ejecución:

| Petición | Situación | Código |
|---|---|---|
| `POST /api/v1/auth/ingresar` | Datos correctos | 200 |
| `GET /api/v1/admin/estudiantes` | Sin token | 401 |
| `GET /api/v1/admin/usuarios` | Con el token de un docente | 403 |
| `POST /api/v1/admin/llamadas` | Motivo muy corto y sin estudiante | 422, con un mensaje por campo |
| `GET /api/v1/admin/no-existe` | Ruta que no existe | 404 |

Las respuestas completas están en `docs/informe/evidencias/api.txt`.
""", encoding="utf-8", newline="\n")

cargas = {n: json.loads((RAIZ / f"reportes/carga/{n}.json").read_text(encoding="utf-8")) for n in ("web-local", "cloud-local")}
total = sum(r["peticiones"] for c in cargas.values() for r in c["resultados"])
errores = sum(r["errores"] for c in cargas.values() for r in c["resultados"])


def tabla(nombre):
    return "| Operación | Usuarios a la vez | Peticiones | Errores | Por segundo | p50 (ms) | p95 (ms) |\n|---|---|---|---|---|---|---|\n" + "".join(
        f"| {r['operacion']} | {r['usuarios']} | {es(r['peticiones'])} | {r['errores']} | {es(r['por_segundo'], 1)} | {es(r['p50_ms'])} | {es(r['p95_ms'])} |\n"
        for r in cargas[nombre]["resultados"] if r["usuarios"] in (1, 10, 20))


e = cargas["cloud-local"]["entorno"]
(PARTES / "carga.md").write_text(f"""**Prueba de carga reproducible.** `scripts/pruebas/carga.py` mide cinco operaciones de lectura con 1, 5, 10 y 20 usuarios a la vez, durante {es(e['segundos_por_medicion'])} segundos cada una. En total fueron {es(total)} peticiones y {errores} errores.

**Condiciones.** Las dos versiones se midieron por separado, el {fecha}, en la misma laptop de {e['nucleos_cliente']} hilos, con el cliente en el mismo equipo y otros programas abiertos. Se subió el límite de peticiones por minuto solo para la medición. **No son medidas de Google Cloud ni del VPS** y no sirven para decir cuál plataforma es más rápida: también cambia la cantidad de datos.

Versión web, con 148 estudiantes:

{tabla('web-local')}
Versión Cloud, con 535 estudiantes y tres años de historia:

{tabla('cloud-local')}
**Qué se corrigió gracias a esta prueba.** Con los datos del colegio completo, el inicio del administrador tardaba 1 591 ms (p50, un usuario). Para saber qué docente debía registrar asistencia se calculaba también el resumen del bimestre, que ahí no se usa. Al separarlos y ajustar PostgreSQL a discos SSD bajó a {es(next(r['p50_ms'] for r in cargas['cloud-local']['resultados'] if r['operacion'].startswith('Inicio') and r['usuarios'] == 1))} ms.

**Lectura.** Con 20 usuarios a la vez el inicio del administrador es lo más lento, porque reúne varios indicadores. Es una pantalla que abren pocas personas. Al publicar se repite la misma prueba contra las direcciones públicas, con el mismo guion.
""", encoding="utf-8", newline="\n")

lista = next(r for r in cargas["cloud-local"]["resultados"] if r["operacion"] == "Lista de estudiantes" and r["usuarios"] == 10)
(RAIZ / "docs/informe/exposicion/resultados.json").write_text(json.dumps({"pruebas": es(bien), "p95": f"{es(lista['p95_ms'])} ms", "textoP95": "p95 de la lista de estudiantes con 10 usuarios a la vez, en una laptop"}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
print(f"{bien} aprobadas, {mal} fallidas, {omitidas} omitidas; {total} peticiones de carga, {errores} errores")

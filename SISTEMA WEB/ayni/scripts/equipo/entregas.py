"""Arma las carpetas entrega-semana-11 y entrega-semana-16 que pide la guía, con lo que ya existe en el proyecto.

    python scripts/equipo/entregas.py [destino]     (requiere openpyxl)

Los resultados de los casos de prueba salen de los reportes JUnit de reportes/actual: sin reporte no se escribe un resultado.
"""

import re
import shutil
import sys
import xml.etree.ElementTree as ET
from collections import Counter
from datetime import datetime
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.properties import PageSetupProperties

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ.parents[1] / "ENTREGAS"
SALIDA = RAIZ / "docs/informe/salida"
REPORTES = RAIZ / "reportes/actual"
REPO = "https://github.com/oscarbalaa/ayni-an"
faltan = []


def copiar(origen, destino):
    origen = Path(origen)
    if not origen.exists():
        faltan.append(str(origen.relative_to(RAIZ)))
        return
    destino.parent.mkdir(parents=True, exist_ok=True)
    if origen.is_dir():
        shutil.copytree(origen, destino, dirs_exist_ok=True, ignore=shutil.ignore_patterns("__pycache__", ".env*", "*.log"))
    else:
        shutil.copy2(origen, destino)


def hoja(libro, titulo, columnas, filas, anchos):
    h = libro.create_sheet(titulo)
    h.append(columnas)
    for f in filas:
        h.append(f)
    for c in h[1]:
        c.font = Font(bold=True, color="FFFFFF")
        c.fill = PatternFill("solid", fgColor="2F6B4F")
    for fila in h.iter_rows():
        for c in fila:
            c.alignment = Alignment(vertical="top", wrap_text=True)
    for i, a in enumerate(anchos, 1):
        h.column_dimensions[get_column_letter(i)].width = a
    h.freeze_panes = "A2"
    # Para exportar a PDF: horizontal, a lo ancho de la hoja y con el encabezado en cada página
    h.page_setup.orientation = "landscape"
    h.page_setup.paperSize = 9
    h.page_setup.fitToHeight = 0
    h.sheet_properties.pageSetUpPr = PageSetupProperties(fitToPage=True)
    h.print_title_rows = "1:1"
    h.auto_filter.ref = h.dimensions
    return h


def casos():
    """(tipo, archivo, caso, resultado, segundos) de cada reporte JUnit"""
    tipos = {"backend": "API y reglas (Pest)", "servicio-ia": "Microservicio de IA (pytest)", "servicio-archivos": "Microservicio de archivos (pytest)", "servicio-suscripciones": "Microservicio de suscripciones (pytest)", "frontend": "Pantallas (Vitest)", "e2e": "Punta a punta, web (Playwright)", "e2e-nube": "Punta a punta, Cloud (Playwright)", "panel": "Panel de control (Pester)"}
    for nombre, tipo in tipos.items():
        ruta = REPORTES / f"{nombre}.xml"
        if not ruta.exists():
            faltan.append(f"reportes/actual/{nombre}.xml")
            continue
        for c in ET.parse(ruta).iter("testcase"):
            hijos = {h.tag for h in c}
            r = "Falló" if hijos & {"failure", "error"} else "Omitido" if "skipped" in hijos else "Aprobado"
            yield tipo, (c.get("classname") or c.get("file") or "").replace("\\", "."), c.get("name"), r, round(float(c.get("time") or 0), 2)
        # Pester escribe NUnit
        for c in ET.parse(ruta).iter("test-case"):
            yield tipo, "ayni.Tests.ps1", c.get("name"), "Aprobado" if c.get("success") == "True" else "Falló", round(float((c.get("time") or "0").replace(",", ".")), 2)


def libro_casos(destino):
    libro = Workbook()
    libro.remove(libro.active)
    datos = list(casos())
    cuenta = Counter((t, r) for t, _, _, r, _ in datos)
    resumen = [[t, cuenta[t, "Aprobado"], cuenta[t, "Falló"], cuenta[t, "Omitido"]] for t in dict.fromkeys(d[0] for d in datos)]
    resumen.append(["Total", *(sum(f[i] for f in resumen) for i in (1, 2, 3))])
    hoja(libro, "Resumen", ["Tipo de prueba", "Aprobadas", "Fallidas", "Omitidas"], resumen, [48, 14, 14, 14])
    requisitos = re.findall(r"^\| (RF-\d{2}) \| ([^|]+) \| (\d+) \| (.+) \|$", (RAIZ / "docs/trazabilidad.md").read_text(encoding="utf8"), re.M)
    hoja(libro, "Por requisito", ["Requisito", "Descripción", "Pruebas", "Dónde se comprueba"], [[a, b, int(n), d.replace("<br>", "\n").replace("`", "")] for a, b, n, d in requisitos], [12, 60, 10, 100])
    hoja(libro, "Casos", ["N.º", "Tipo", "Archivo", "Caso", "Resultado", "Segundos"], [[i, *d] for i, d in enumerate(datos, 1)], [7, 34, 44, 90, 12, 11])
    destino.parent.mkdir(parents=True, exist_ok=True)
    libro.save(destino)
    return resumen


def libro_diccionario(destino):
    libro = Workbook()
    libro.remove(libro.active)
    tablas, campos, grupo, tabla = [], [], "", ""
    for linea in (RAIZ / "docs/bd/diccionario.md").read_text(encoding="utf8").splitlines():
        if linea.startswith("## "):
            grupo = linea[3:]
        elif linea.startswith("### "):
            tabla = linea[4:].strip("`")
            tablas.append([grupo, tabla, ""])
        elif linea.startswith("| `"):
            campos.append([grupo, tabla, *[c.strip().strip("`").replace("\\|", "|") for c in re.split(r"(?<!\\)\|", linea)[1:7]]])
        elif linea.startswith("- `ck_"):
            campos.append([grupo, tabla, linea[3 : linea.index("`", 3)], "Restricción", "", "CHECK", "", linea.split(": ", 1)[1].strip("`")])
        elif tablas and linea and not tablas[-1][2] and linea[0] not in "|#*-":
            tablas[-1][2] = linea
    hoja(libro, "Tablas", ["Grupo", "Tabla", "Para qué sirve"], tablas, [32, 28, 90])
    hoja(libro, "Campos", ["Grupo", "Tabla", "Campo", "Tipo", "Nulo", "Clave", "Por defecto", "Descripción"], campos, [28, 26, 28, 24, 8, 26, 26, 70])
    destino.parent.mkdir(parents=True, exist_ok=True)
    libro.save(destino)


for semana, informe in ((11, "Informe_Avance_Unidad_II_Grupo_02"), (16, "Informe_Final_Unidad_III_Grupo_02")):
    e = DESTINO / f"entrega-semana-{semana}"
    for ext in ("docx", "pdf"):
        copiar(SALIDA / f"{informe}.{ext}", e / f"informe/{informe}.{ext}")
        if semana == 16:
            copiar(SALIDA / f"Articulo_cientifico_Grupo_02.{ext}", e / f"informe/Articulo_cientifico_Grupo_02.{ext}")
    d = RAIZ / "docs/informe/diagramas"
    for origen, nombre in (("arquitectura-nube", "arquitectura"), ("arquitectura-web", "arquitectura_web"), ("secuencia-riesgo", "secuencia"), ("modelo-datos", "modelo_datos")):
        copiar(d / f"{origen}.png", e / f"diagramas/{nombre}.png")
    (e / "codigo").mkdir(parents=True, exist_ok=True)
    (e / "codigo/enlace_repositorio.txt").write_text(f"Repositorio: {REPO}\nCarpeta: SISTEMA WEB/ayni\nInstalación: README.md y docs/manual/instalacion.md\n", encoding="utf8")
    copiar(RAIZ / "backend/database/migrations", e / "base-datos/migraciones-y-seeders/migrations")
    copiar(RAIZ / "backend/database/seeders", e / "base-datos/migraciones-y-seeders/seeders")
    copiar(RAIZ / "docs/bd/ayni_esquema.sql", e / "base-datos/schema.sql")
    copiar(RAIZ / "docs/bd/diccionario.md", e / "base-datos/diccionario_datos.md")
    libro_diccionario(e / "base-datos/diccionario_datos.xlsx")
    resumen = libro_casos(e / "pruebas/casos_prueba.xlsx")
    copiar(RAIZ / "docs/informe/evidencias", e / "pruebas/evidencias")
    for ext in ("docx", "pdf"):
        copiar(SALIDA / f"plan_migracion.{ext}", e / f"despliegue/plan_migracion.{ext}")
        copiar(RAIZ / f"1. INICIO/MANUAL/Manual de usuario.{ext}", e / f"manuales/manual_usuario.{ext}")
        copiar(SALIDA / f"manual_tecnico.{ext}", e / f"manuales/manual_tecnico.{ext}")
        copiar(RAIZ / f"1. INICIO/MANUAL/Manual de instalación.{ext}", e / f"manuales/manual_instalacion.{ext}")
        copiar(SALIDA / f"DECLARACION_DE_AUTENTICIDAD.{ext}", e / f"DECLARACION_DE_AUTENTICIDAD.{ext}")
    copiar(d / "arquitectura-nube.png", e / "despliegue/diagramas/arquitectura-nube.png")
    copiar(d / "arquitectura-web.png", e / "despliegue/diagramas/arquitectura-web.png")
    copiar(RAIZ / "despliegue", e / "despliegue/configuracion")
    copiar(RAIZ / "docker/app/Dockerfile", e / "despliegue/dockerfiles/academico.Dockerfile")
    for s in ("ia", "archivos", "suscripciones"):
        copiar(RAIZ / f"servicios/{s}/Dockerfile", e / f"despliegue/dockerfiles/{s}.Dockerfile")
    for compose in ("docker-compose.yml", "docker-compose.nube.yml", "docker-compose.vps.yml", "docker-compose.observabilidad.yml"):
        copiar(RAIZ / compose, e / "despliegue" / compose)
    copiar(RAIZ.parents[1] / "docker-compose.coolify.yml", e / "despliegue/docker-compose.coolify.yml")
    copiar(RAIZ / "docs/api", e / "despliegue/api-openapi")
    if semana == 16:
        for a in ("AYNI_Exposicion_Final.pptx", "AYNI_Exposicion_Final.pdf"):
            copiar(RAIZ / "docs/informe/exposicion" / a, e / "exposicion" / a)
        for ext in ("docx", "pdf"):
            copiar(SALIDA / f"guion.{ext}", e / f"exposicion/guion.{ext}")

print(f"Entregas en {DESTINO} ({datetime.now():%d/%m/%Y %H:%M})")
for f in resumen:
    print(*f, sep=" | ")
if faltan:
    print("\nFalta:", *sorted(set(faltan)), sep="\n- ")

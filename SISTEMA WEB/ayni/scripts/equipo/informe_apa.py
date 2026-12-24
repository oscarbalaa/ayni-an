"""Arma los informes de las Unidades II y III en Word con la norma APA 7 y el diseño del informe de la Unidad I.

    python scripts/equipo/informe_apa.py [unidad-2 | unidad-3 | plan | tecnico]     (requiere python-docx y Pillow)

El texto está en docs/informe/apa/*.md. Además del Markdown habitual:
    # Capítulo: X        capítulo con número romano; sus ## y ### se numeran solos
    {{parte}}            incluye docs/informe/apa/partes/parte.md
    Tabla (clave): X     título de la tabla que sigue; "Anchos: 2,1,3" y "Nota: …" son opcionales
    ![X](ruta){clave}    figura; admite ancho=12 (cm), alto=0.7 (recorte) y "Nota: …" en la línea que sigue
    @t:clave  @f:clave   se cambian por "Tabla N" y "Figura N"
Después, scripts/equipo/word-a-pdf.ps1 actualiza los índices y exporta el PDF.
"""

import io
import re
import sys
from datetime import date
from pathlib import Path

import docx
from docx.enum.section import WD_ORIENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn
from docx.shared import Cm, Pt
from PIL import Image

INFORME = Path(__file__).resolve().parents[2] / "docs/informe"
APA = INFORME / "apa"
SALIDA = INFORME / "salida"
DOCUMENTOS = {
    "unidad-2": ("Informe de avance del producto de la Unidad II", "Informe_Avance_Unidad_II_Grupo_02"),
    "unidad-3": ("Informe técnico final del producto de la Unidad III", "Informe_Final_Unidad_III_Grupo_02"),
    "plan": ("Plan de migración a la nube", "plan_migracion"),
    "tecnico": ("Manual técnico y de despliegue", "manual_tecnico"),
}
MESES = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()
HOY = date.today()
FECHA = f"{HOY.day} de {MESES[HOY.month - 1]} de {HOY.year}"
ROMANOS = "I II III IV V VI VII VIII IX X XI XII XIII XIV XV XVI XVII XVIII".split()
ANCHO = 15.9  # cm útiles con márgenes de 2,54


def leer(ruta: Path) -> str:
    texto = ruta.read_text(encoding="utf8").replace("\r\n", "\n")
    return re.sub(r"^\{\{([\w-]+)\}\}$", lambda m: leer(APA / "partes" / f"{m[1]}.md").strip(), texto, flags=re.M)


def bloques(texto: str):
    """Divide el Markdown en (tipo, datos)"""
    lineas, i = texto.split("\n"), 0
    pend = {}
    while i < len(lineas):
        l = lineas[i]
        if not l.strip():
            i += 1
        elif m := re.match(r"(#{1,4}) (.+)", l):
            yield "titulo", (len(m[1]), m[2].strip())
            i += 1
        elif l.startswith("```"):
            j = next(k for k in range(i + 1, len(lineas)) if lineas[k].startswith("```"))
            yield "codigo", lineas[i + 1 : j]
            i = j + 1
        elif m := re.match(r"Tabla \(([\w-]+)\): (.+)", l):
            pend = {"clave": m[1], "titulo": m[2]}
            i += 1
        elif m := re.match(r"Anchos: (.+)", l):
            pend["anchos"] = [float(x) for x in m[1].split(",")]
            i += 1
        elif l.startswith("|"):
            j = i
            while j < len(lineas) and lineas[j].startswith("|"):
                j += 1
            filas = [[c.strip().replace("\\|", "|") for c in re.split(r"(?<!\\)\|", f.strip().strip("|") if not f.strip().endswith("\\|") else f)] for f in lineas[i:j]]
            assert "clave" in pend, f"Tabla sin título: {l[:80]}"
            nota, j = _nota(lineas, j)
            yield "tabla", {**pend, "filas": [filas[0], *filas[2:]], "nota": nota}
            pend, i = {}, j
        elif m := re.match(r"!\[(.+)\]\(([^)]+)\)\{([^}]+)\}", l):
            clave, *op = m[3].split()
            nota, i = _nota(lineas, i + 1)
            yield "figura", {"clave": clave, "titulo": m[1], "ruta": m[2], "nota": nota, **dict(o.split("=") if "=" in o else (o, True) for o in op)}
        elif m := re.match(r"- (.+)", l):
            yield "vineta", m[1]
            i += 1
        elif m := re.match(r"(\d+)\. (.+)", l):
            yield "numero", (m[1], m[2])
            i += 1
        elif l.strip() == "---pagina---":
            yield "pagina", None
            i += 1
        else:
            j = i
            while j < len(lineas) and lineas[j].strip() and not re.match(r"[#|`!-]|\d+\. |Tabla \(", lineas[j]) or j == i:
                j += 1
            yield "parrafo", " ".join(lineas[i:j])
            i = j


def _nota(lineas, i):
    j = i
    while j < len(lineas) and not lineas[j].strip():
        j += 1
    if j < len(lineas) and lineas[j].startswith("Nota: "):
        return lineas[j][6:], j + 1
    return "Elaboración propia.", i


class Informe:
    def __init__(self, nombre):
        subtitulo, self.archivo = DOCUMENTOS[nombre]
        self.d = docx.Document(INFORME / "plantilla-apa.docx")
        self.id = 100
        self._portada(subtitulo)
        self.piezas = list(bloques(leer(APA / f"{nombre}.md")))
        self._numerar()
        self._indices()
        for tipo, datos in self.piezas:
            getattr(self, tipo)(datos)
        self.d.core_properties.title = f"Proyecto AYNI. {subtitulo}"
        self.d.core_properties.author = "Grupo 02"
        SALIDA.mkdir(exist_ok=True)
        self.d.save(SALIDA / f"{self.archivo}.docx")
        palabras = sum(len(p.text.split()) for p in self.d.paragraphs)
        print(f"{self.archivo}.docx: {palabras} palabras, {self.n['t']} tablas, {self.n['f']} figuras")

    def _portada(self, subtitulo):
        for p in self.d.paragraphs:
            if p.text.startswith("Informe del producto"):
                p.runs[0].text = subtitulo
            elif re.match(r"\d+ de \w+ de 2026", p.text):
                p.runs[0].text = FECHA
        for f in self.d.tables[0].rows:
            if f.cells[0].text.startswith("Fecha"):
                f.cells[1].paragraphs[0].runs[0].text = FECHA
            if f.cells[0].text.startswith("Demostración"):
                f.cells[0].paragraphs[0].runs[0].text = "Versión publicada:"
                f.cells[1].paragraphs[0].runs[0].text = "https://ayni.ruta-practica.com (web) y https://ayni-642956566479.us-central1.run.app (Cloud)"

    def _numerar(self):
        """Números de capítulos, tablas y figuras antes de escribir, para resolver las referencias"""
        self.num, self.n = {}, {"t": 0, "f": 0}
        cap = sec = sub = 0
        en_cap, piezas = False, []
        for tipo, datos in self.piezas:
            if tipo == "titulo":
                nivel, t = datos
                if nivel == 1:
                    en_cap = t.startswith("Capítulo: ")
                    if en_cap:
                        cap += 1
                        sec = sub = 0
                        t = f"Capítulo {ROMANOS[cap - 1]}: {t[10:]}"
                elif en_cap and nivel == 2:
                    sec, sub = sec + 1, 0
                    t = f"{cap}.{sec} {t}"
                elif en_cap and nivel == 3:
                    sub += 1
                    t = f"{cap}.{sec}.{sub} {t}"
                datos = (nivel, t)
            elif tipo in ("tabla", "figura"):
                k = tipo[0]
                self.n[k] += 1
                assert (k, datos["clave"]) not in self.num, f"Clave repetida: {datos['clave']}"
                self.num[k, datos["clave"]] = datos["n"] = self.n[k]
            piezas.append((tipo, datos))
        self.piezas = piezas
        texto = leer(APA / f"{next(k for k, v in DOCUMENTOS.items() if v[1] == self.archivo)}.md")
        for (k, clave) in self.num:
            if not re.search(rf"@{k}:{clave}\b", texto):
                print(f"  sin mención en el texto: {k}:{clave}")

    def ref(self, texto):
        return re.sub(r"@([tf]):([\w-]*\w)", lambda m: f"{'Tabla' if m[1] == 't' else 'Figura'}\u00a0{self.num[m[1], m[2]]}", texto)

    # --- texto ---
    def _runs(self, p, texto, tam=None, negrita=False):
        for trozo in re.split(r"(\*\*\*.+?\*\*\*|\*\*.+?\*\*|`[^`]+`|(?<![\w*])\*[^*\s][^*]*\*)", self.ref(texto)):
            if not trozo:
                continue
            b = negrita
            i = c = False
            if trozo.startswith("***"):
                trozo, b, i = trozo[3:-3], True, True
            elif trozo.startswith("**"):
                trozo, b = trozo[2:-2], True
            elif trozo.startswith("`"):
                trozo, c = trozo[1:-1], True
            elif trozo.startswith("*") and trozo.endswith("*") and len(trozo) > 2:
                trozo, i = trozo[1:-1], True
            if c:
                # Permite cortar rutas y nombres largos sin mostrar un guion
                trozo = re.sub(r"([/_.:?&=-])(?=\w)", "\\1\u200b", trozo) if tam else trozo
            r = p.add_run(trozo)
            r.bold, r.italic = b or None, i or None
            if c:
                r.font.name = "Consolas"
                r.font.size = Pt((tam or 12) - (1 if tam else 1.5))
            elif tam:
                r.font.size = Pt(tam)

    def _p(self, estilo=None, espacio=None, sangria=None, despues=None):
        p = self.d.add_paragraph(style=estilo)
        f = p.paragraph_format
        if espacio:
            f.line_spacing = espacio
        if sangria is not None:
            f.first_line_indent = Cm(sangria)
        if despues is not None:
            f.space_after = Pt(despues)
        return p

    def titulo(self, datos):
        nivel, t = datos
        if nivel == 4:
            # APA, nivel 4: negrita con sangría; aquí en su propia línea
            p = self._p()
            p.paragraph_format.keep_with_next = True
            self._runs(p, t, negrita=True)
            return
        p = self.d.add_paragraph(style=f"Heading {nivel}")
        p.paragraph_format.keep_with_next = True
        if nivel == 1:
            p.paragraph_format.page_break_before = True
        self._runs(p, t)

    def parrafo(self, t):
        if t.startswith("Ref: "):
            p = self._p()
            p.paragraph_format.left_indent, p.paragraph_format.first_line_indent = Cm(1.27), Cm(-1.27)
            return self._runs(p, t[5:])
        self._runs(self._p(), t)

    def vineta(self, t):
        self._runs(self._p("List Bullet"), t)

    def numero(self, datos):
        p = self._p()
        p.paragraph_format.left_indent, p.paragraph_format.first_line_indent = Pt(54), Pt(-21.6)
        self._runs(p, f"{datos[0]}. {datos[1]}")

    def pagina(self, _):
        self.d.add_paragraph().add_run().add_break(WD_BREAK.PAGE)

    def codigo(self, lineas):
        for k, l in enumerate(lineas):
            p = self._p(espacio=1.0, sangria=0, despues=10 if k == len(lineas) - 1 else 0)
            p.paragraph_format.left_indent = Cm(0.76)
            p.paragraph_format.keep_together = True
            p.paragraph_format.keep_with_next = k < len(lineas) - 1 and len(lineas) <= 42
            p._p.get_or_add_pPr().insert_element_before(parse_xml(f'<w:shd {nsdecls("w")} w:val="clear" w:color="auto" w:fill="F2F2F2"/>'), "w:tabs", "w:spacing", "w:ind", "w:jc")
            r = p.add_run(l or " ")
            r.font.name, r.font.size = "Consolas", Pt(8.5)

    # --- campos ---
    def _campo(self, p, orden, texto, negrita=None):
        for tipo in ("begin", None, "separate", "t", "end"):
            r = p.add_run()
            r.bold = negrita
            if tipo is None:
                e = OxmlElement("w:instrText")
                e.set(qn("xml:space"), "preserve")
                e.text = f" {orden} "
            elif tipo == "t":
                r.text = texto
                continue
            else:
                e = OxmlElement("w:fldChar")
                e.set(qn("w:fldCharType"), tipo)
            r._r.append(e)

    def _indices(self):
        def cabecera(t, salto):
            p = self._p(sangria=0)
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.page_break_before = salto
            p.add_run(t).bold = True

        cabecera("Índice", True)
        self._campo(self._p(sangria=0), 'TOC \\o "1-3" \\h \\z \\u', "Actualice los campos para ver el índice.")
        for tipo, nombre, titulo in (("tabla", "Tabla", "Índice de tablas"), ("figura", "Figura", "Índice de figuras")):
            piezas = [d for t, d in self.piezas if t == tipo]
            if not piezas:
                continue
            cabecera(titulo, True)
            for d in piezas:
                p = self.d.add_paragraph(style="table of figures" if "table of figures" in [s.name for s in self.d.styles] else "Table of Figures")
                p._p.get_or_add_pPr().insert_element_before(parse_xml(f'<w:tabs {nsdecls("w")}><w:tab w:val="right" w:leader="dot" w:pos="9026"/></w:tabs>'), "w:spacing", "w:ind", "w:jc")
                p.paragraph_format.right_indent = Cm(1)
                self._runs(p, f"{nombre} {d['n']}. {d['titulo']}")
                p.add_run("\t")
                self._campo(p, f"PAGEREF _{nombre}{d['n']} \\h", "0")

    def _leyenda(self, nombre, d):
        p = self.d.add_paragraph(style="Caption")
        p.paragraph_format.keep_with_next = True
        self.id += 1
        ini = parse_xml(f'<w:bookmarkStart {nsdecls("w")} w:id="{self.id}" w:name="_{nombre}{d["n"]}"/>')
        p._p.append(ini)
        p.add_run(f"{nombre} ").bold = True
        self._campo(p, f"SEQ {nombre} \\* ARABIC", str(d["n"]), True)
        p.add_run().add_break()
        r = p.add_run(self.ref(d["titulo"]))
        r.italic = True
        p._p.append(parse_xml(f'<w:bookmarkEnd {nsdecls("w")} w:id="{self.id}"/>'))

    def _pie(self, nota):
        p = self._p(espacio=1.0, sangria=0, despues=12)
        r = p.add_run("Nota.")
        r.italic, r.font.size = True, Pt(11)
        self._runs(p, " " + nota, 11)

    # --- figuras y tablas ---
    def figura(self, d):
        ruta = (INFORME / d["ruta"]).resolve()
        im = Image.open(ruta).convert("RGB")
        captura = "capturas" in d["ruta"]
        alto = float(d.get("alto", 0.68 if "/pc/" in d["ruta"] else 1.9 if captura else 0))
        if alto:
            im = im.crop((0, 0, im.width, min(im.height, int(im.width * alto))))
        tope = 1500 if captura else 2600
        if im.width > tope:
            im = im.resize((tope, round(im.height * tope / im.width)), Image.LANCZOS)
        if captura:
            # Borde fino: las pantallas claras no se distinguen del papel
            marco = Image.new("RGB", (im.width + 4, im.height + 4), "#bbbbbb")
            marco.paste(im, (2, 2))
            im = marco
        b = io.BytesIO()
        im.save(b, "JPEG", quality=90, subsampling=0) if captura else im.save(b, "PNG", optimize=True)
        b.seek(0)
        horizontal = "horizontal" in d
        ancho = float(d.get("ancho", 24 if horizontal else 15.5 if not captura else 14.2 if "/pc/" in d["ruta"] else 6.5))
        maximo = 11.5 if horizontal else 18.5
        ancho = min(ancho, maximo * im.width / im.height)
        if horizontal:
            self._seccion(True)
        self._leyenda("Figura", d)
        p = self._p(espacio=1.0, sangria=0)
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.keep_with_next = True
        dib = p.add_run().add_picture(b, width=Cm(ancho))
        dib._inline.docPr.set("descr", self.ref(d["titulo"]))
        self._pie(d["nota"])
        if horizontal:
            self._seccion(False)

    def _seccion(self, horizontal):
        s = self.d.add_section()
        s.orientation = WD_ORIENT.LANDSCAPE if horizontal else WD_ORIENT.PORTRAIT
        a, b = sorted((s.page_width, s.page_height))
        s.page_width, s.page_height = (b, a) if horizontal else (a, b)
        s.different_first_page_header_footer = False

    def _anchos(self, filas):
        """Reparte el ancho según el texto de cada columna, sin bajar de su palabra más larga"""
        limpio = lambda c: re.sub(r"[*`]", "", c)
        cols = list(zip(*filas))
        pala = [max(len(w) for c in col for w in re.split(r"[\s/_​-]", limpio(c)) or [""]) for col in cols]
        largo = [sum(len(limpio(c)) for c in col) / len(col) for col in cols]
        minimo = [min(4.2, 0.35 + 0.165 * w) for w in pala]
        peso = [max(1, x) ** 0.75 for x in largo]
        total = ANCHO if sum(largo) > 45 or len(cols) > 4 else min(ANCHO, max(10, sum(minimo) * 1.6))
        libre = max(0, total - sum(minimo))
        w = [m + libre * k / sum(peso) for m, k in zip(minimo, peso)]
        return [x * total / sum(w) for x in w]

    def tabla(self, d):
        self._leyenda("Tabla", d)
        filas = d["filas"]
        n = len(filas[0])
        for f in filas:
            assert len(f) == n, f"Fila con {len(f)} columnas y no {n}: {f}"
        w = d.get("anchos")
        w = [x * ANCHO / sum(w) for x in w] if w else self._anchos(filas)
        t = self.d.add_table(rows=0, cols=n)
        t.alignment, t.autofit = 1, False
        t._tbl.tblPr.append(parse_xml(f'<w:tblCellMar {nsdecls("w")}><w:top w:w="30" w:type="dxa"/><w:left w:w="80" w:type="dxa"/><w:bottom w:w="30" w:type="dxa"/><w:right w:w="80" w:type="dxa"/></w:tblCellMar>'))
        for g, x in zip(t._tbl.tblGrid.findall(qn("w:gridCol")), w):
            g.set(qn("w:w"), str(round(x * 567)))
        numerica = [len(filas) > 1 and all(re.fullmatch(r"[*<≈~+−–\-]*\s*[\d ., %/+−]*\**|—|", f[c]) for f in filas[1:]) for c in range(n)]
        for k, f in enumerate(filas):
            fila = t.add_row()
            pr = fila._tr.get_or_add_trPr()
            pr.append(OxmlElement("w:cantSplit"))
            if k == 0:
                pr.append(OxmlElement("w:tblHeader"))
            for c, (celda, texto) in enumerate(zip(fila.cells, f)):
                celda.width = Cm(w[c])
                bordes = {"top": k == 0, "bottom": k in (0, len(filas) - 1)}
                celda._tc.get_or_add_tcPr().append(parse_xml(f'<w:tcBorders {nsdecls("w")}>' + "".join(f'<w:{x} w:val="single" w:sz="8" w:color="000000"/>' if on else f'<w:{x} w:val="nil"/>' for x, on in (("top", bordes["top"]), ("left", 0), ("bottom", bordes["bottom"]), ("right", 0))) + "</w:tcBorders>"))
                p = celda.paragraphs[0]
                p.paragraph_format.line_spacing, p.paragraph_format.first_line_indent = 1.0, Cm(0)
                p.paragraph_format.space_after = Pt(0)
                if c and numerica[c]:
                    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                # La cabecera y las dos primeras filas no se separan del título; la última, de la nota
                p.paragraph_format.keep_with_next = k < 2 or k == len(filas) - 1 or len(filas) <= 7
                self._runs(p, texto, 8.5, negrita=k == 0)
        self._pie(d["nota"])


if __name__ == "__main__":
    for nombre in sys.argv[1:] or DOCUMENTOS:
        Informe(nombre)

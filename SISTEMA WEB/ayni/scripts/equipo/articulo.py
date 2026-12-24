"""Arma el artículo científico en Word con maquetación de revista: ficha y resumen arriba, cuerpo a dos columnas.

    python scripts/equipo/articulo.py       (requiere python-docx y Pillow; el PDF sale con word-a-pdf.ps1)

El cuerpo está en docs/informe/apa/articulo.md, con el dialecto de informe_apa.py y además:
    Ecuacion: nombre     ecuación numerada, definida en ECUACIONES
    $A_i$                símbolo con subíndice
    ## !X                apartado final sin número
"""

import io
import re

import docx
from docx.enum.section import WD_SECTION
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_TAB_ALIGNMENT
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn
from docx.shared import Cm, Pt, RGBColor
from informe_apa import APA, INFORME, SALIDA, Informe, bloques, leer
from PIL import Image

ARCHIVO = "Articulo_cientifico_Grupo_02"
TITULO = "Predicción explicable del riesgo académico dentro del bimestre: evaluación de un modelo monótono frente a reglas en una plataforma multicloud"
AUTORES = [("Oscar Isaac Balarezo Castañeda", "*"), ("Lucciano Sebastián Camargo Herrera", ""), ("Sofía Sharon Flores García", ""), ("José Gerardo Núñez Chávez", ""), ("Jerson Ramírez Aranda", "")]
FILIACION = "Escuela Profesional de Ingeniería de Sistemas e Informática, Universidad Nacional del Santa, Nuevo Chimbote, Perú"
CLAVES = ["Alerta temprana escolar", "Riesgo académico", "Árboles potenciados", "Inteligencia artificial explicable", "Microservicios", "Computación en la nube"]
KEYWORDS = ["School early warning", "Academic risk", "Gradient boosting", "Explainable AI", "Microservices", "Cloud computing"]
RESUMEN = "Los colegios registran asistencia, notas y conducta, pero suelen reunirlas cuando el bimestre ya terminó. Este trabajo presenta AYNI, una plataforma web que estima el riesgo académico en las semanas 3, 5 y 7 de cada bimestre y explica cada resultado. Se comparó un conjunto de árboles potenciados con restricciones monótonas contra un motor de reglas y una regresión logística, con 15 576 evaluaciones sintéticas de 535 estudiantes separadas por año. En la prueba de 2026, el modelo obtuvo una PR-AUC de 0,658 (IC 95 %: 0,563 a 0,735), frente a 0,465 de las reglas. La mejora se concentró en la precisión de los avisos (0,719 frente a 0,602); la sensibilidad no cambió de forma significativa y el modelo no avisó antes. Tampoco se demostró que la conducta y las llamadas a Dirección mejoren la predicción. El modelo funciona como un servicio que recibe solo indicadores numéricos y tiene a las reglas como respaldo; la plataforma se desplegó en dos nubes: los servicios en Google Cloud y los archivos en Amazon S3. Los resultados validan el procedimiento y la arquitectura, no el acierto con estudiantes reales."
ABSTRACT = "Schools record attendance, grades and behaviour, but often bring them together only after the grading period has ended. This paper presents AYNI, a web platform that estimates academic risk in weeks 3, 5 and 7 of each two-month period and explains every result. A gradient boosting model with monotonic constraints was compared with a rule engine and a logistic regression on 15,576 synthetic assessments of 535 students, split by year. On the 2026 test data the model reached a PR-AUC of 0.658 (95% CI: 0.563 to 0.735), against 0.465 for the rules. The gain came from the precision of the alerts (0.719 vs. 0.602); sensitivity did not change significantly and the model did not warn earlier. Behaviour records and referrals to the principal were not shown to improve the prediction. The model runs as a service that receives only numerical indicators and falls back to the rules; the platform was deployed across two clouds, with services on Google Cloud and files on Amazon S3. The results validate the procedure and the architecture, not the accuracy with real students."
AZUL, GRIS = RGBColor(0x1F, 0x4E, 0x79), RGBColor(0x55, 0x55, 0x55)
COLUMNA, PAGINA = 8.4, 17.4
FUENTE = "Times New Roman"


# --- ecuaciones de Word (OMML) ---
def _t(x, recto=False):
    return f'<m:r>{"<m:rPr><m:nor/></m:rPr>" if recto else ""}<w:rPr><w:rFonts w:ascii="Cambria Math" w:hAnsi="Cambria Math"/></w:rPr><m:t xml:space="preserve">{x}</m:t></m:r>'


def _sub(a, b, recto=False):
    return f"<m:sSub><m:e>{_t(a, recto)}</m:e><m:sub>{_t(b)}</m:sub></m:sSub>"


def _frac(a, b):
    return f"<m:f><m:num>{a}</m:num><m:den>{b}</m:den></m:f>"


def _suma(desde, hasta, que):
    return f'<m:nary><m:naryPr><m:chr m:val="∑"/><m:limLoc m:val="undOvr"/></m:naryPr><m:sub>{_t(desde)}</m:sub><m:sup>{_t(hasta)}</m:sup><m:e>{que}</m:e></m:nary>'


ECUACIONES = {
    "objetivo": [_sub("y", "i") + _t("=") + '<m:d><m:dPr><m:begChr m:val="{"/><m:endChr m:val=""/></m:dPr><m:e><m:eqArr>'
                 + f'<m:e>{_t("1   ")}{_t("si ", True)}{_sub("A", "i")}{_t("&lt;85")}{_t("  o  ", True)}{_sub("G", "i")}{_t("&lt;11")}</m:e>'
                 + f'<m:e>{_t("0   ")}{_t("en otro caso", True)}</m:e></m:eqArr></m:e></m:d>'],
    "aditiva": [_t("ln") + _frac(_sub("p", "i"), _t("1−") + _sub("p", "i")) + _t("=") + _sub("φ", "0") + _t("+") + _suma("j=1", "14", _sub("φ", "ij"))],
    "metricas": [_sub("F", "1") + _t("=") + _frac(_t("2PS"), _t("P+S")),
                 _t("BS=") + _frac(_t("1"), _t("N")) + _suma("i=1", "N", f'<m:sSup><m:e><m:d><m:e>{_sub("p", "i")}{_t("−")}{_sub("y", "i")}</m:e></m:d></m:e><m:sup>{_t("2")}</m:sup></m:sSup>')],
}


class Articulo(Informe):
    def __init__(self):
        self.d = docx.Document()
        self.id, self.eq = 100, 0
        self._estilo()
        self.texto_md = leer(APA / "articulo.md")
        self.piezas = list(bloques(self.texto_md))
        self._numerar()
        self._cabecera()
        self._columnas(2)
        for tipo, datos in self.piezas:
            getattr(self, tipo)(datos)
        self._columnas(1)  # reparte la última página entre las dos columnas
        self.d.core_properties.title, self.d.core_properties.author = TITULO, "Grupo 02"
        self.d.save(SALIDA / f"{ARCHIVO}.docx")
        print(f"{ARCHIVO}.docx: {sum(len(p.text.split()) for p in self.d.paragraphs)} palabras")

    def _estilo(self):
        s = self.d.sections[0]
        s.page_width, s.page_height = Cm(21), Cm(29.7)
        s.left_margin = s.right_margin = Cm(1.8)
        s.top_margin, s.bottom_margin = Cm(2.1), Cm(2)
        s.header_distance = s.footer_distance = Cm(1)
        n = self.d.styles["Normal"]
        n.font.name, n.font.size = FUENTE, Pt(9.5)
        n.element.rPr.rFonts.set(qn("w:eastAsia"), FUENTE)
        n.element.rPr.append(parse_xml(f'<w:lang {nsdecls("w")} w:val="es-PE"/>'))
        n.paragraph_format.space_after, n.paragraph_format.line_spacing = Pt(0), 1.06
        for k in (1, 2):
            h = self.d.styles[f"Heading {k}"]
            h.font.name, h.font.size, h.font.bold, h.font.italic = FUENTE, Pt(10), k == 1, k == 2
            h.font.color.rgb = RGBColor(0, 0, 0)
            h.element.rPr.rFonts.attrib.clear()
            h.element.rPr.rFonts.set(qn("w:ascii"), FUENTE)
            h.element.rPr.rFonts.set(qn("w:hAnsi"), FUENTE)
            h.paragraph_format.space_before, h.paragraph_format.space_after = Pt(12 if k == 1 else 9), Pt(5 if k == 1 else 4)
        self.d.settings.element.insert(1, parse_xml(f'<w:autoHyphenation {nsdecls("w")} w:val="1"/>'))
        s.different_first_page_header_footer = True
        p = s.header.paragraphs[0]
        p.style = n
        p.paragraph_format.tab_stops.add_tab_stop(Cm(PAGINA), WD_TAB_ALIGNMENT.RIGHT)
        self._corre(p, "O. I. Balarezo Castañeda et al.", 8, italica=True)
        self._corre(p, "\tManuscrito del Grupo 02, Universidad Nacional del Santa (2026)", 8, italica=True)
        for primera, pie in ((False, s.footer), (True, s.first_page_footer)):
            q = pie.paragraphs[0]
            q.alignment = WD_ALIGN_PARAGRAPH.CENTER
            if primera:
                q.alignment = WD_ALIGN_PARAGRAPH.LEFT
                self._linea(q, "top")
                self._corre(q, "* Autor de correspondencia, coordinador del grupo.", 7.5)
                q = pie.add_paragraph()
                self._corre(q, "Manuscrito académico no enviado a ninguna revista ni revisado por pares. 24 de diciembre de 2026. Resultados obtenidos con datos sintéticos.", 7.5)
                q = pie.add_paragraph()
                q.alignment = WD_ALIGN_PARAGRAPH.CENTER
            self._campo(q, "PAGE", "1")
            for r in q.runs:
                r.font.size = Pt(8)

    def _corre(self, p, texto, tam=None, negrita=None, italica=None, color=None, sobre=False):
        r = p.add_run(texto)
        r.bold, r.italic, r.font.superscript = negrita, italica, sobre or None
        if tam:
            r.font.size = Pt(tam)
        if color:
            r.font.color.rgb = color
        return r

    def _linea(self, p, lado, grosor=4):
        p._p.get_or_add_pPr().insert_element_before(parse_xml(f'<w:pBdr {nsdecls("w")}><w:{lado} w:val="single" w:sz="{grosor}" w:space="3" w:color="000000"/></w:pBdr>'), "w:shd", "w:tabs", "w:spacing", "w:ind", "w:jc")

    def _bordes(self, celda, **lados):
        celda._tc.get_or_add_tcPr().append(parse_xml(f'<w:tcBorders {nsdecls("w")}>' + "".join(f'<w:{x} w:val="single" w:sz="{lados[x]}" w:color="000000"/>' for x in ("top", "bottom") if x in lados) + "</w:tcBorders>"))

    def _columnas(self, n):
        """Lo que sigue va a n columnas, en la misma página"""
        s = self.d.add_section(WD_SECTION.CONTINUOUS)
        s.different_first_page_header_footer = False
        c = s._sectPr.find(qn("w:cols"))
        c.set(qn("w:num"), str(n))
        c.set(qn("w:space"), str(round((PAGINA - 2 * COLUMNA) * 567)))

    def _cabecera(self):
        # Franja de la institución
        t = self.d.add_table(rows=1, cols=2)
        t.autofit = False
        izq, der = t.rows[0].cells
        izq.width, der.width = Cm(4.2), Cm(PAGINA - 4.2)
        for c in (izq, der):
            self._bordes(c, top=4, bottom=18)
            c.vertical_alignment = 1
        plantilla = docx.Document(INFORME / "plantilla-apa.docx")
        logo = next(r.target_part.blob for r in plantilla.part.rels.values() if "image" in r.reltype)
        p = izq.paragraphs[0]
        p.paragraph_format.space_before = p.paragraph_format.space_after = Pt(4)
        p.add_run().add_picture(io.BytesIO(logo), width=Cm(3.4))
        for k, (x, tam, neg) in enumerate((("Universidad Nacional del Santa", 12, None), ("Facultad de Ingeniería · Ingeniería de Sistemas e Informática", 8.5, None), ("Código y datos: https://github.com/oscarbalaa/ayni-an", 8, None))):
            p = der.paragraphs[0] if k == 0 else der.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
            self._corre(p, x, tam, neg, color=AZUL if k == 2 else None)
        p = self.d.add_paragraph()
        p.paragraph_format.space_before, p.paragraph_format.space_after = Pt(14), Pt(2)
        self._corre(p, "Artículo de investigación", 9, color=GRIS)
        p = self.d.add_paragraph()
        p.paragraph_format.space_after, p.paragraph_format.line_spacing = Pt(10), 1.05
        p._p.get_or_add_pPr().insert_element_before(OxmlElement("w:suppressAutoHyphens"), "w:spacing", "w:ind", "w:jc")
        self._corre(p, TITULO, 17)
        p = self.d.add_paragraph()
        p.paragraph_format.space_after = Pt(5)
        for k, (a, marca) in enumerate(AUTORES):
            self._corre(p, (", " if k else "") + a.replace(" ", "\u00a0"), 11.5)
            self._corre(p, "a" + ("," + marca if marca else ""), 11.5, sobre=True)
        p = self.d.add_paragraph()
        p.paragraph_format.space_after = Pt(10)
        self._corre(p, "a", 8, sobre=True)
        self._corre(p, " " + FILIACION, 8, italica=True)
        for izquierda, titulo, lista, cuerpo, idioma in (("INFORMACIÓN", "RESUMEN", ("Palabras clave:", CLAVES), RESUMEN, None), ("ARTICLE INFO", "ABSTRACT", ("Keywords:", KEYWORDS), ABSTRACT, "en-US")):
            self._ficha(izquierda, titulo, lista, cuerpo, idioma)

    def _ficha(self, izquierda, titulo, lista, cuerpo, idioma):
        t = self.d.add_table(rows=2, cols=3)
        t.autofit = False
        anchos = (4.9, 0.5, PAGINA - 5.4)
        for f, fila in enumerate(t.rows):
            for c, celda in enumerate(fila.cells):
                celda.width = Cm(anchos[c])
                if c != 1:
                    self._bordes(celda, **({"top": 8, "bottom": 4} if f == 0 else {}))
        for c, x in ((0, izquierda), (2, titulo)):
            p = t.cell(0, c).paragraphs[0]
            p.paragraph_format.space_before = p.paragraph_format.space_after = Pt(3)
            r = self._corre(p, x, 8)
            r._r.get_or_add_rPr().append(parse_xml(f'<w:spacing {nsdecls("w")} w:val="14"/>'))
        p = t.cell(1, 0).paragraphs[0]
        p.paragraph_format.space_before = Pt(4)
        self._corre(p, lista[0], 8, italica=True)
        for x in lista[1]:
            self._corre(t.cell(1, 0).add_paragraph(), x, 8)
        p = t.cell(1, 2).paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        p.paragraph_format.space_before, p.paragraph_format.space_after = Pt(4), Pt(7)
        r = self._corre(p, cuerpo, 8.5)
        if idioma:
            r._r.get_or_add_rPr().append(parse_xml(f'<w:lang {nsdecls("w")} w:val="{idioma}"/>'))
        self.d.add_paragraph().paragraph_format.line_spacing = Pt(4)

    def _numerar(self):
        self.num, self.n = {}, {"t": 0, "f": 0}
        sec = sub = 0
        for k, (tipo, datos) in enumerate(self.piezas):
            if tipo == "titulo":
                nivel, t = datos
                if t.startswith("!"):
                    t = t[1:]
                elif nivel == 1:
                    sec, sub = sec + 1, 0
                    t = f"{sec}. {t}"
                else:
                    sub += 1
                    t = f"{sec}.{sub}. {t}"
                self.piezas[k] = (tipo, (nivel, t))
            elif tipo in ("tabla", "figura"):
                self.n[tipo[0]] += 1
                self.num[tipo[0], datos["clave"]] = datos["n"] = self.n[tipo[0]]
                assert f"@{tipo[0]}:{datos['clave']}" in self.texto_md, f"Sin mención: {datos['clave']}"

    def ref(self, texto):
        return re.sub(r"@([tf]):([\w-]*\w)", lambda m: f"{'Tabla' if m[1] == 't' else 'Fig.'}\u00a0{self.num[m[1], m[2]]}", texto)

    def _con_simbolos(self, p, texto, tam=None):
        for k, trozo in enumerate(re.split(r"\$([^$]+)\$", texto)):
            if k % 2 == 0:
                self._runs(p, trozo, tam)
            else:
                m = re.match(r"([^_]+)_\{?(\w+)\}?", trozo)
                self._corre(p, m[1], tam, italica=True)
                self._corre(p, m[2], tam, italica=True).font.subscript = True

    def titulo(self, datos):
        nivel, t = datos
        p = self.d.add_paragraph(style=f"Heading {nivel}")
        p.paragraph_format.keep_with_next = True
        r = p.add_run(t)
        self.primero = True
        if nivel == 2 and not re.match(r"\d", t):
            r.bold, r.italic = True, False

    def parrafo(self, t):
        p = self.d.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        f = p.paragraph_format
        if t.startswith("Ecuacion: "):
            self.primero = True
            for k, e in enumerate(ECUACIONES[t[10:]]):
                self.eq += 1
                p = self.d.add_paragraph() if k else p
                p.alignment = WD_ALIGN_PARAGRAPH.LEFT
                p.paragraph_format.space_before = p.paragraph_format.space_after = Pt(5)
                p.paragraph_format.tab_stops.add_tab_stop(Cm(COLUMNA / 2), WD_TAB_ALIGNMENT.CENTER)
                p.paragraph_format.tab_stops.add_tab_stop(Cm(COLUMNA), WD_TAB_ALIGNMENT.RIGHT)
                p.add_run("\t")
                p._p.append(parse_xml(f'<m:oMath {nsdecls("m", "w")}>{e}</m:oMath>'))
                p.add_run(f"\t({self.eq})")
        elif t.startswith("Ref: "):
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            f.left_indent, f.first_line_indent, f.space_after, f.line_spacing = Cm(0.5), Cm(-0.5), Pt(1.5), 1
            self._runs(p, t[5:], 8)
        else:
            f.first_line_indent = Cm(0 if getattr(self, "primero", True) else 0.42)
            self.primero = False
            self._con_simbolos(p, t)

    def _leyenda(self, etiqueta, texto, abajo):
        p = self.d.add_paragraph()
        p.paragraph_format.space_before, p.paragraph_format.space_after = Pt(4 if abajo else 9), Pt(10 if abajo else 3)
        p.paragraph_format.line_spacing = 1
        p.paragraph_format.keep_with_next = not abajo
        self._corre(p, etiqueta, 8, True)
        if abajo:
            self._runs(p, " " + texto, 8)
        else:
            p.add_run().add_break()
            self._runs(p, texto, 8)

    def figura(self, d):
        completa = "completa" in d
        if completa:
            self._columnas(1)
        b = io.BytesIO()
        Image.open(INFORME / d["ruta"]).convert("RGB").save(b, "PNG", optimize=True)
        b.seek(0)
        p = self.d.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before, p.paragraph_format.keep_with_next = Pt(8), True
        dib = p.add_run().add_picture(b, width=Cm(15 if completa else COLUMNA - 0.5))
        dib._inline.docPr.set("descr", d["titulo"])
        self._leyenda(f"Fig. {d['n']}.", d["titulo"], True)
        if completa:
            self._columnas(2)

    def tabla(self, d):
        self._leyenda(f"Tabla {d['n']}", d["titulo"], False)
        w = [x * COLUMNA / sum(d["anchos"]) for x in d["anchos"]]
        t = self.d.add_table(rows=0, cols=len(w))
        t.autofit = False
        t._tbl.tblPr.append(parse_xml(f'<w:tblCellMar {nsdecls("w")}><w:left w:w="30" w:type="dxa"/><w:right w:w="30" w:type="dxa"/></w:tblCellMar>'))
        for k, f in enumerate(d["filas"]):
            for c, (celda, x) in enumerate(zip(t.add_row().cells, f)):
                celda.width = Cm(w[c])
                self._bordes(celda, **({"top": 8, "bottom": 4} if k == 0 else {"bottom": 8} if k == len(d["filas"]) - 1 else {}))
                p = celda.paragraphs[0]
                p.paragraph_format.line_spacing, p.paragraph_format.keep_with_next = 1, True
                p.paragraph_format.space_before = p.paragraph_format.space_after = Pt(1.5)
                if c:
                    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
                self._runs(p, x, 7.5)
        p = self.d.add_paragraph()
        p.paragraph_format.space_before, p.paragraph_format.space_after = Pt(3), Pt(10)
        self._runs(p, d["nota"], 7.5)


if __name__ == "__main__":
    Articulo()

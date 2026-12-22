// Arma los informes de las Unidades II y III, el plan de migración, el artículo y el manual técnico (Word y PDF)
// a partir de docs/informe/*.md. Cada {{parte}} se reemplaza por docs/informe/partes/<parte>.md.
// Uso: node informes.mjs [nombre…]
//   AYNI_SALIDA    carpeta de salida (por defecto "../docs/informe/salida")
//   AYNI_CHROMIUM  navegador, si el de Playwright no está instalado
//   AYNI_PANDOC    ruta de pandoc, si no está en el PATH
import { chromium } from '@playwright/test'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const INFORME = join(dirname(fileURLToPath(import.meta.url)), '../docs/informe')
const SALIDA = resolve(process.env.AYNI_SALIDA ?? join(INFORME, 'salida'))
const DOCUMENTOS = {
  'informe-unidad-2': ['Informe de avance: Unidad II', 'Informe_Avance_Unidad_II_Grupo_02', true],
  'informe-unidad-3': ['Informe final: Unidad III', 'Informe_Final_Unidad_III_Grupo_02', true],
  'plan-de-migracion': ['Plan de migración a la nube', 'plan_migracion', true],
  'manual-tecnico': ['Manual técnico', 'manual_tecnico', true],
  'exposicion/guion': ['Guion de la exposición final', 'guion', false],
  'partes/declaracion': ['Declaración de autenticidad', 'DECLARACION_DE_AUTENTICIDAD', false],
  articulo: ['Predicción explicable del riesgo académico en una plataforma multicloud para colegios', 'Articulo_cientifico_Grupo_02', false],
}
const AUTORES = ['Balarezo Castañeda Oscar Isaac', 'Camargo Herrera Lucciano Sebastián', 'Flores García Sofía Sharon', 'Núñez Chávez José Gerardo', 'Ramírez Aranda Jerson']

const leer = (ruta) => readFileSync(ruta, 'utf8').replace(/\r\n/g, '\n')
const faltan = new Set()
/** Los títulos de una parte bajan hasta quedar por debajo del que la contiene */
function incluir(texto) {
  let nivel = 1
  return texto
    .split('\n')
    .map((linea) => {
      const titulo = linea.match(/^(#+) /)
      if (titulo) nivel = titulo[1].length
      const parte = linea.match(/^\{\{([\w-]+)\}\}$/)
      if (!parte) return linea
      const ruta = join(INFORME, 'partes', `${parte[1]}.md`)
      if (!existsSync(ruta)) {
        faltan.add(parte[1])
        return `**[Falta la parte ${parte[1]}]**`
      }
      const cuerpo = leer(ruta).trim()
      const menor = Math.min(9, ...[...cuerpo.matchAll(/^(#+) /gm)].map((m) => m[1].length))
      return cuerpo.replace(/^(#+) /gm, (_, a) => `${'#'.repeat(a.length - menor + nivel + 1)} `)
    })
    .join('\n')
}

const CSS = `
body { font-family: 'Segoe UI', 'Noto Sans', Arial, sans-serif; font-size: 10.5pt; color: #222; line-height: 1.45; max-width: none; margin: 0; padding: 0; }
h1, h2, h3, h4 { color: #1f4d3a; line-height: 1.2; break-after: avoid; }
h1 { font-size: 18pt; border-bottom: 1.5px solid #cfdcd5; padding-bottom: 3pt; margin-top: 24pt; }
h2 { font-size: 13.5pt; margin-top: 16pt; } h3 { font-size: 11.5pt; }
.capitulos h1 { break-before: page; }
.portada { height: 245mm; display: flex; flex-direction: column; justify-content: space-between; text-align: center; break-after: page; }
.portada h1 { break-before: auto !important; border: 0; font-size: 26pt; margin: 0; }
.portada p { margin: 3pt 0; } .portada .grande { font-size: 14pt; font-weight: 600; }
.portada table { width: auto; margin: 0 auto; } .portada td { border: 0; padding: 1pt 8pt; text-align: left; }
#TOC { break-after: page; } #TOC ul { list-style: none; padding-left: 14pt; } #TOC > ul { padding-left: 0; } #TOC a { color: #222; text-decoration: none; }
table { border-collapse: collapse; width: 100%; margin: 8pt 0; font-size: 9pt; }
p:has(+ table), p:has(+ pre), p:has(+ div.sourceCode) { break-after: avoid; }
tr { break-inside: avoid; } thead { display: table-header-group; }
th, td { border: 1px solid #d5dad7; padding: 3.5pt 5pt; vertical-align: top; text-align: left; overflow-wrap: anywhere; }
th { background: #eaf2ee; }
img { max-width: 100%; max-height: 210mm; } figure { margin: 8pt 0; break-inside: avoid; text-align: center; } figcaption { font-size: 9pt; color: #555; }
code { font-size: 8.8pt; background: #f2f4f3; padding: 0 2pt; } pre { background: #f2f4f3; padding: 6pt; font-size: 8.3pt; white-space: pre-wrap; break-inside: avoid; } pre code { padding: 0; }
a { color: #1d5d90; overflow-wrap: anywhere; }
`
const pandoc = (args) => execFileSync(process.env.AYNI_PANDOC ?? 'pandoc', args, { env: { ...process.env, LANG: 'C.UTF-8', LC_ALL: 'C.UTF-8' } })

const pedidos = process.argv.slice(2)
const temporal = mkdtempSync(join(tmpdir(), 'ayni-informes-'))
mkdirSync(SALIDA, { recursive: true })
const navegador = await chromium.launch(process.env.AYNI_CHROMIUM ? { executablePath: process.env.AYNI_CHROMIUM } : {})
const fecha = new Intl.DateTimeFormat('es-PE', { dateStyle: 'long', timeZone: 'America/Lima' }).format(new Date())
for (const [nombre, [titulo, archivo, capitulos]] of Object.entries(DOCUMENTOS)) {
  if (pedidos.length && !pedidos.includes(nombre)) continue
  const md = join(temporal, `${basename(nombre)}.md`)
  // Una línea en blanco antes de cada lista: pandoc la necesita
  writeFileSync(md, incluir(leer(join(INFORME, `${nombre}.md`))).replace(/^(?!\s*[-*+] |\s*\d+\. |\s*$|\||>|#|```)(.+)\n(\s*(?:[-*+]|\d+\.) )/gm, '$1\n\n$2'))
  const comunes = ['--from', 'markdown+pipe_tables+link_attributes-yaml_metadata_block', '--resource-path', INFORME, '-M', 'lang=es-PE', '-M', 'toc-title=Contenido', ...(capitulos ? ['--toc', '--toc-depth=2', '--number-sections'] : [])]
  const docente = 'Dr. Mirko Martín Manrique Ronceros'
  const plantilla = join(INFORME, '../manual/plantilla.docx')
  pandoc([md, ...comunes, '-M', `title=${titulo}`, '-M', 'subtitle=Proyecto AYNI: plataforma web de gestión académica y seguimiento del estudiante en la nube',
    ...(capitulos ? ['Universidad Nacional del Santa · Ingeniería de Sistemas e Informática', 'Aplicaciones en la Nube · 2026-II · Grupo 02', ...AUTORES, `Docente: ${docente}`].flatMap((a) => ['-M', `author=${a}`]) : []),
    '-M', `date=${fecha}`, '--reference-doc', plantilla, '-o', join(SALIDA, `${archivo}.docx`)])

  const portada = capitulos
    ? `<div class="portada"><div><p class="grande">UNIVERSIDAD NACIONAL DEL SANTA</p><p>Facultad de Ingeniería</p><p>Escuela Profesional de Ingeniería de Sistemas e Informática</p></div><div><h1>${titulo}</h1><p class="grande">Proyecto AYNI</p><p>Plataforma web de gestión académica y seguimiento del estudiante en la nube</p></div><div><p><b>Curso:</b> Aplicaciones en la Nube</p><p><b>Docente:</b> ${docente}</p><p><b>Ciclo:</b> 2026-II &nbsp; <b>Grupo:</b> 02</p><br><p><b>Integrantes</b></p><p>${AUTORES.join('<br>')}</p></div><div><p>Nuevo Chimbote, Perú</p><p>${fecha}</p></div></div>`
    : `<h1 style="border:0;text-align:center">${titulo}</h1>`
  const css = join(temporal, 'informe.css')
  writeFileSync(css, CSS)
  const html = join(temporal, `${basename(nombre)}.html`)
  pandoc([md, ...comunes, '--standalone', '--embed-resources', '--css', css, '-M', `pagetitle=${titulo}`, '-V', `include-before=${portada}`, '-o', html])
  if (capitulos) writeFileSync(html, readFileSync(html, 'utf8').replace('<body>', '<body class="capitulos">'))
  const pagina = await navegador.newPage()
  await pagina.goto(pathToFileURL(html).href)
  await pagina.pdf({ path: join(SALIDA, `${archivo}.pdf`), format: 'A4', printBackground: true, displayHeaderFooter: true, headerTemplate: '<span></span>', outline: true, tagged: true,
    footerTemplate: `<div style="width:100%;font-size:8pt;color:#777;padding:0 18mm;display:flex;justify-content:space-between"><span>AYNI · Grupo 02</span><span><span class="pageNumber"></span> / <span class="totalPages"></span></span></div>`,
    margin: { top: '20mm', bottom: '20mm', left: '18mm', right: '18mm' } })
  await pagina.close()
  console.log(`${archivo}: .docx y .pdf listos`)
}
await navegador.close()
rmSync(temporal, { recursive: true, force: true })
if (faltan.size) {
  console.error(`Faltan partes: ${[...faltan].join(', ')}`)
  process.exitCode = 1
}

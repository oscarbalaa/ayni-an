// M15 - Arma los manuales finales (Word y PDF) a partir de docs/manual/*.md y sus capturas
//   (el de usuario, ilustrado, con manual-usuario.mjs),
//   y la lista de verificación (docs/lista-de-verificacion.md).
//   Word: pandoc (índice que Word actualiza al abrir) · PDF: pandoc → HTML → Chromium (índice con enlaces)
// Uso: node manuales.mjs [--revisar]
//   AYNI_DOCS   carpeta docs (por defecto ../docs)
//   AYNI_IMG    ilustraciones y logos (por defecto ../frontend/src/assets)
//   AYNI_SALIDA carpeta de salida (por defecto "../1. INICIO/MANUAL")
// Con --revisar falla si alguna captura citada no existe.
import { chromium } from '@playwright/test'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { ESTILO, manualUsuario, tamano } from './manual-usuario.mjs'

const aqui = dirname(fileURLToPath(import.meta.url))
const DOCS = resolve(process.env.AYNI_DOCS ?? join(aqui, '../docs'))
const MANUAL = join(DOCS, 'manual')
const IMG = resolve(process.env.AYNI_IMG ?? join(aqui, '../frontend/src/assets'))
const SALIDA = resolve(process.env.AYNI_SALIDA ?? join(aqui, '../1. INICIO/MANUAL'))
const REVISAR = process.argv.includes('--revisar')
const faltan = new Set()

const leer = (archivo) => readFileSync(join(MANUAL, archivo), 'utf8').replace(/\r\n/g, '\n')

/** Secciones "## …" de un archivo: [{ titulo, cuerpo }] (el título sin su número) */
function secciones(archivo) {
  const partes = leer(archivo).split(/^## /m)
  return partes.slice(1).map((p) => {
    const [titulo, ...resto] = p.split('\n')
    return { titulo: titulo.replace(/^\d+\.\s*/, '').trim(), cuerpo: resto.join('\n').trim() }
  })
}

/** Baja un nivel los encabezados y quita su número manual (pandoc los numera) */
const bajar = (texto, niveles) =>
  texto.replace(
    /^(#{1,5}) (?:\d+\.\s*)?(.+)$/gm,
    (_, almohadillas, t) => `${'#'.repeat(almohadillas.length + niveles)} ${t}`,
  )

/**
 * Las capturas son de página completa: para el manual se recortan (el celular, a su primera pantalla),
 * se achican y pasan a JPEG. Se anotan aquí y se convierten con Chromium antes de armar los documentos.
 */
const imagenes = new Map()
function preparar(origen, tipo) {
  const { ancho: a, alto: h } = tamano(origen)
  const recorte = Math.min(h, Math.round(a * (tipo === 'pc' ? 1.5 : 2.2)))
  const anchoFinal = Math.min(a, tipo === 'pc' ? 1100 : 520)
  const destino = join(temporal, 'imagenes', `${tipo}-${basename(origen, '.png')}.jpg`)
  const imagen = { origen, recorte, ancho: anchoFinal, alto: Math.round((recorte * anchoFinal) / a) }
  imagenes.set(destino, imagen)
  return { ruta: destino, ...imagen }
}

async function convertirImagenes(navegador) {
  mkdirSync(join(temporal, 'imagenes'), { recursive: true })
  const pagina = await navegador.newPage()
  for (const [destino, { origen, recorte, ancho, alto }] of imagenes) {
    const src = `data:image/png;base64,${readFileSync(origen).toString('base64')}`
    const jpeg = await pagina.evaluate(
      async ({ src, recorte, ancho, alto }) => {
        const img = new Image()
        img.src = src
        await img.decode()
        const lienzo = document.createElement('canvas')
        lienzo.width = ancho
        lienzo.height = alto
        const ctx = lienzo.getContext('2d')
        ctx.imageSmoothingQuality = 'high'
        ctx.drawImage(img, 0, 0, img.naturalWidth, recorte, 0, 0, ancho, alto)
        return lienzo.toDataURL('image/jpeg', 0.85).split(',')[1]
      },
      { src, recorte, ancho, alto },
    )
    writeFileSync(destino, Buffer.from(jpeg, 'base64'))
  }
  await pagina.close()
}

/** Imagen lista para el manual, con su ancho en cm para que no pase de anchoMax ni de altoMax */
function imagen(alt, origen, tipo, anchoMax, altoMax) {
  const { ruta, ancho: a, alto: h } = preparar(origen, tipo)
  return `![${alt}](${ruta}){width=${Math.min(anchoMax, (altoMax * a) / h).toFixed(1)}cm}`
}

/**
 * Capturas: rutas absolutas y tamaño para Word y PDF. Una captura de PC sola en su línea va junto a la
 * del celular (misma pantalla) si existe. Las que están dentro de tablas se achican.
 */
function capturas(texto) {
  return texto
    .split('\n')
    .map((linea) => {
      const sola = linea.match(/^!\[([^\]]*)\]\(capturas\/pc\/([^)]+)\)\s*$/)
      if (sola) {
        const [, alt, archivo] = sola
        const pc = join(MANUAL, 'capturas/pc', archivo)
        const celular = join(MANUAL, 'capturas/celular', archivo)
        if (!existsSync(pc)) {
          faltan.add(`pc/${archivo}`)
          return `*(Captura pendiente: ${alt || archivo})*`
        }
        if (!existsSync(celular)) return imagen(alt, pc, 'pc', 16, 19)
        return `::: {.par}\n${imagen(`${alt} (PC)`, pc, 'pc', 11.5, 17)} ${imagen(`${alt} (celular)`, celular, 'celular', 4.6, 17)}\n:::`
      }
      return linea.replace(/!\[([^\]]*)\]\(capturas\/(pc|celular)\/([^)]+)\)/g, (_, alt, tipo, archivo) => {
        const ruta = join(MANUAL, 'capturas', tipo, archivo)
        if (!existsSync(ruta)) {
          faltan.add(`${tipo}/${archivo}`)
          return `*(Captura pendiente)*`
        }
        return imagen(alt, ruta, tipo, tipo === 'pc' ? 5.6 : 3.8, 9)
      })
    })
    .join('\n')
}

/** Quita las notas internas ("> Sección del Módulo N…") y los enlaces a otros .md del repositorio */
const limpiar = (texto) =>
  texto
    .replace(/^> Sección del Módulo.*\n?/gm, '')
    .replace(/\[([^\]]+)\]\((?!https?:)[^)]*\.md\)/g, '$1')
    .replace(/`(usuario-\d+[^`]*|instalacion)\.md`/g, 'este manual')
    // GitHub acepta una lista pegada al párrafo; pandoc necesita una línea en blanco antes
    .replace(/^(?!\s*[-*+] |\s*\d+\. |\s*$|\||>|#|```)(.+)\n(\s*[-*+] )/gm, '$1\n\n$2')

// ---------------------------------------------------------------- Manual de instalación

function manualInstalacion() {
  // La publicación en el hosting es solo del equipo: no va en el manual que se entrega
  return secciones('instalacion.md')
    .filter((s) => !/^(Publicar|Monitoreo)/.test(s.titulo))
    .map((s) => ({ ...s, cuerpo: s.cuerpo.replace(/^\| (Publicar:|.*CREDENCIALES_PRIVADAS).*\n/gm, '') }))
    .map(
      (s) =>
        `# ${s.titulo}\n\n${bajar(s.cuerpo, -1).replace(/^(#{1,5}) /gm, (m, a) => `${'#'.repeat(Math.max(2, a.length))} `)}`,
    )
    .map(limpiar)
    .map(capturas)
    .join('\n\n')
}

// ---------------------------------------------------------------- Lista de verificación (M13)

function listaVerificacion() {
  const texto = readFileSync(join(DOCS, 'lista-de-verificacion.md'), 'utf8').replace(/\r\n/g, '\n')
  return limpiar(bajar(texto.replace(/^# .+\n/, ''), -1)).replace(/^> Módulo \d+\. /m, '> ')
}

// ---------------------------------------------------------------- Salida

const img = (archivo) => pathToFileURL(join(IMG, archivo.endsWith('.svg') ? '' : 'img', archivo)).href
const LETRA = `@font-face { font-family: 'Nunito Sans Variable'; font-weight: 200 1000; src: url('${pathToFileURL(join(MANUAL, 'fuentes/nunito-sans-latin-wght-normal.woff2')).href}') format('woff2'); }`
// Lo que sale de pandoc: índice, código e imágenes
const CSS_PANDOC = `
body { max-width: none; padding: 0; --c: #a3492a; --f: #fdeee3; --b: #f7d5bf; }
header { display: none; }
h1 { font-size: 22pt; color: var(--c); margin: 24pt 0 9pt; }
.portada h1 { margin: 11mm 0 0; } #TOC + h1 { margin-top: 0; } h1 code { background: none; padding: 0; } col { width: auto !important; }
table { break-inside: auto; } li:has(> label) { list-style: none; margin-left: -12pt; }
#TOC { break-after: page; } #TOC h2 { font-size: 26pt; margin-top: 0; }
#TOC ul { list-style: none; padding-left: 14pt; } #TOC > ul { padding-left: 0; } #TOC > ul > li { font-weight: 750; margin-top: 7pt; } #TOC ul ul { font-weight: 400; }
#TOC a { display: flex; text-decoration: none; color: #2b3437; } #TOC a > span { margin-right: 6pt; } #TOC a[data-p]::after { content: attr(data-p); margin-left: auto; }
img { max-width: 100%; height: auto; border: 1pt solid #d8d3cd; border-radius: 6pt; }
.portada img { border: 0; border-radius: 0; max-width: none; }
.portada img:not(.colinas) { width: auto; }
.par img { max-height: 170mm; }
ol { padding-left: 18pt; }
`

const fecha = new Intl.DateTimeFormat('es-PE', { dateStyle: 'long', timeZone: 'America/Lima' }).format(new Date())
const portada = (titulo, lema) =>
  `<div class="portada"><img class="logo" src="${img('logo-ayni.svg')}"><h1>${titulo}</h1><h2>${lema}</h2><img class="colinas" src="${img('colinas-1672.webp')}"><div class="amigos"><img src="${img('piki-640.webp')}"><img src="${img('tambo-640.webp')}"></div><div class="pie">IEP El Señor es mi Pastor · Grupo 02 · ${fecha}</div></div>`

const paginaHtml = (titulo, cuerpo, extra = '') =>
  `<!doctype html><html lang="es-PE"><head><meta charset="utf-8"><title>${titulo}</title><style>${LETRA}${ESTILO}${extra}</style></head><body>${cuerpo}</body></html>`

// pandoc lee los argumentos según el idioma del sistema: con UTF-8 las tildes llegan bien
const pandoc = (args) => execFileSync('pandoc', args, { env: { ...process.env, LANG: 'C.UTF-8', LC_ALL: 'C.UTF-8' } })
const LECTOR = [
  '--from',
  'markdown+fenced_divs+bracketed_spans+pipe_tables+link_attributes+ascii_identifiers',
  '--resource-path',
  MANUAL,
]
const INDICE = ['--toc', '--toc-depth=2', '-M', 'toc-title=Contenido', '-M', 'lang=es-PE']

function escribirWord(nombre, md, numerar) {
  // La portada va como título para que quede antes del índice
  const portadaWord = join(temporal, `${nombre}.yaml`)
  const lamina = join(temporal, `portada-${nombre}.jpg`).replaceAll('\\', '/')
  writeFileSync(portadaWord, `title: "![${nombre} de AYNI](<${lamina}>){width=17cm}"\n`)
  pandoc([
    md,
    ...LECTOR,
    ...INDICE,
    ...(numerar ? ['--number-sections'] : []),
    '--metadata-file',
    portadaWord,
    '--reference-doc',
    join(MANUAL, 'plantilla.docx'),
    '-o',
    join(SALIDA, `${nombre}.docx`),
  ])
}

/** Página de cada enlace interno, leída de los destinos del PDF de Chromium (sus diccionarios van sin comprimir) */
function paginasDe(pdf) {
  const t = pdf.toString('latin1')
  const objetos = new Map([...t.matchAll(/(?:^|\n)(\d+) 0 obj\n?([\s\S]*?)endobj/g)].map((m) => [m[1], m[2]]))
  const orden = []
  const recorrer = (o) => {
    const cuerpo = objetos.get(o) ?? ''
    const hijos = cuerpo.match(/\/Kids\s*\[([^\]]*)\]/)
    if (hijos) for (const h of hijos[1].matchAll(/(\d+) 0 R/g)) recorrer(h[1])
    else orden.push(o)
  }
  recorrer(t.match(/\/Type\s*\/Catalog[\s\S]*?\/Pages (\d+) 0 R/)?.[1] ?? t.match(/\/Pages (\d+) 0 R/)[1])
  const paginas = {}
  for (const m of t.matchAll(/\/([^\s/[\]()<>]+)\s*\[(\d+) 0 R\s*\/XYZ/g))
    paginas[m[1].replace(/#([0-9A-Fa-f]{2})/g, (_, h) => String.fromCharCode(parseInt(h, 16)))] =
      orden.indexOf(m[2]) + 1
  return paginas
}

async function escribirPdf(nombre, html) {
  const archivo = join(temporal, `${nombre}.html`)
  writeFileSync(archivo, html)
  const pagina = await navegador.newPage()
  await pagina.goto(pathToFileURL(archivo).href)
  await pagina.evaluate(() => document.fonts.ready)
  const op = { preferCSSPageSize: true, printBackground: true, outline: true, tagged: true }
  // Primera pasada para saber en qué página cae cada título; la segunda lleva el índice completo
  const paginas = paginasDe(await pagina.pdf(op))
  const sin = await pagina.evaluate((paginas) => {
    const faltan = []
    for (const a of document.querySelectorAll('.indice a, #TOC a')) {
      const p = paginas[decodeURIComponent(a.hash.slice(1))]
      if (p) (a.closest('.indice') ? a.querySelector('span') : a).dataset.p = p
      else faltan.push(a.hash)
    }
    return faltan
  }, paginas)
  if (sin.length) throw new Error(`${nombre}: títulos sin página en el índice: ${sin.join(', ')}`)
  await pagina.pdf({ ...op, path: join(SALIDA, `${nombre}.pdf`) })
  await pagina.close()
}

/** Láminas (portada, marcos y dibujos) como imágenes, para el Word */
async function escribirLaminas(laminas) {
  const archivo = join(temporal, 'laminas.html')
  const cuerpo = [...laminas]
    .map(
      ([n, h]) =>
        `<div id="${n}" style="width:174mm;padding:${n.startsWith('portada') ? 0 : '4pt'};background:#fff">${h}</div>`,
    )
    .join('')
  writeFileSync(archivo, paginaHtml('Láminas', cuerpo, CSS_LAMINAS))
  const pagina = await navegador.newPage({ deviceScaleFactor: 2, viewport: { width: 900, height: 1200 } })
  await pagina.goto(pathToFileURL(archivo).href)
  await pagina.evaluate(() => document.fonts.ready)
  for (const n of laminas.keys())
    await pagina.locator(`[id="${n}"]`).screenshot({ path: join(temporal, `${n}.jpg`), type: 'jpeg', quality: 86 })
  await pagina.close()
}
const CSS_LAMINAS =
  '.portada { height: 232mm; padding-top: 12mm; border-radius: 12pt; } .portada .colinas { height: 104mm; }'

const temporal = mkdtempSync(join(tmpdir(), 'ayni-manuales-'))
mkdirSync(SALIDA, { recursive: true })

const usuario = manualUsuario(leer('usuario.md'), {
  capturas: join(MANUAL, 'capturas'),
  img,
  imagenPara: (n) => join(temporal, `${n}.jpg`).replaceAll('\\', '/'),
})
const conPandoc = [
  ['Manual de instalación', manualInstalacion(), 'Para poner AYNI en marcha en tu computadora, paso a paso', ''],
  ['Lista de verificación', listaVerificacion(), 'El recorrido completo para comprobar que todo funciona', ''],
]
const problemas = [...usuario.errores, ...[...faltan].map((f) => `falta la captura ${f}`)]
if (problemas.length) {
  console.error(
    `Manuales con pendientes (las capturas se toman con scripts/equipo/capturas.ps1):\n- ${problemas.join('\n- ')}`,
  )
  if (REVISAR) process.exit(1)
}

// AYNI_CHROMIUM: otro Chrome si el de Playwright no está instalado (por ejemplo, fuera del contenedor)
const navegador = await chromium.launch(process.env.AYNI_CHROMIUM ? { executablePath: process.env.AYNI_CHROMIUM } : {})
await convertirImagenes(navegador)

// Manual de usuario
const lema = 'Notas, asistencia y acompañamiento, explicados con calma para todo el colegio'
for (const [nombre, sub] of [['Manual de usuario', lema], ...conPandoc.map(([n, , s]) => [n, s])])
  usuario.laminas.set(`portada-${nombre}`, portada(nombre, sub))
await escribirLaminas(usuario.laminas)
const grupos = usuario.indice.reduce((g, x) => (x.nivel === 1 ? g.push([x]) : g.at(-1).push(x), g), [])
const indice = `<nav class="indice"><h1>Contenido</h1><div class="grupo">${grupos
  .map(
    (g) =>
      `<div class="bloque" style="--c:${usuario.COLORES[g[0].rol][0]};--b:${usuario.COLORES[g[0].rol][2]}">${g
        .map(
          (x) =>
            `<a class="n${x.nivel}" href="#${x.ancla}">${x.nivel === 1 && x.numero ? `<i>${x.numero}</i>` : ''}${x.titulo}<span></span></a>`,
        )
        .join('')}</div>`,
  )
  .join('')}</div></nav>`
await escribirPdf(
  'Manual de usuario',
  paginaHtml(
    'Manual de usuario de AYNI',
    portada('Manual de usuario', lema) + indice + usuario.html,
    `.indice span::after { content: attr(data-p); }${usuario.paginas}`,
  ),
)
const mdUsuario = join(temporal, 'usuario.md')
writeFileSync(mdUsuario, usuario.word)
escribirWord('Manual de usuario', mdUsuario, false)
console.log('Manual de usuario: .docx y .pdf listos')

for (const [nombre, cuerpo, sub, extra] of conPandoc) {
  const md = join(temporal, `${nombre}.md`)
  writeFileSync(md, cuerpo)
  escribirWord(nombre, md, true)
  const suelto = join(temporal, `${nombre}-cuerpo.html`)
  pandoc([md, ...LECTOR, ...INDICE, '--number-sections', '--standalone', '-M', `pagetitle=${nombre}`, '-o', suelto])
  const interior = readFileSync(suelto, 'utf8').match(/<body>([\s\S]*)<\/body>/)[1]
  await escribirPdf(nombre, paginaHtml(`${nombre} de AYNI`, portada(nombre, sub) + interior, CSS_PANDOC + extra))
  console.log(`${nombre}: .docx y .pdf listos`)
}
await navegador.close()
rmSync(temporal, { recursive: true, force: true })

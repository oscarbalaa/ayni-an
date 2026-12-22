// Manual de usuario ilustrado: convierte docs/manual/usuario.md en HTML (PDF) y en Markdown de pandoc (Word).
//   # Título {rol=… mascota=…}   capítulo; "Aprenderás: a; b" arma su lista
//   !!(pc/archivo){marcas="x,y x,y" desde=0 hasta=900} pie   captura en su marco; "+ texto" explica cada marca
//   !!par(a|b|c) pie             capturas una junto a otra
//   > Piki: · > Tambo: · > Nota: · P:/R: · {{bloque}}
// Las marcas se miden en píxeles sobre la captura de PC, de 1280 de ancho.
import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const ANCHO = 1280
const COLORES = {
  estudiante: ['#a3492a', '#fdeee3', '#f7d5bf'],
  docente: ['#1b6e64', '#e6f4f1', '#bfe0da'],
  admin: ['#6b4768', '#f5edf5', '#dfcadd'],
  todos: ['#2c6a4c', '#edf5ee', '#c9e0cd'],
}
const SALTO = '```{=openxml}\n<w:p><w:r><w:br w:type="page"/></w:r></w:p>\n```\n'

const id = (t) =>
  t
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '')

const enLinea = (t) =>
  t
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/\*\*(.+?)\*\*/g, '<b>$1</b>')
    .replace(/\*(.+?)\*/g, '<em>$1</em>')
    .replace(/`(.+?)`/g, '<code>$1</code>')

/** Ancho y alto de un PNG, leídos de su cabecera */
export function tamano(ruta) {
  const b = readFileSync(ruta)
  return { ancho: b.readUInt32BE(16), alto: b.readUInt32BE(20) }
}

const pasos = (lista) =>
  `<div class="camino">${lista.map(([t, d], i) => `<div><i>${i + 1}</i><b>${t}</b><span>${d}</span></div>`).join('')}</div>`

const tarjeta = (rol, titulo, lineas) =>
  `<div class="tarjeta" style="--c:${COLORES[rol][0]};--f:${COLORES[rol][1]};--b:${COLORES[rol][2]}"><h4>${titulo}</h4><ol>${lineas.map((l) => `<li>${enLinea(l)}</li>`).join('')}</ol></div>`

const bloques = (img) => ({
  guias: [
    'Piki, la vizcacha, acompaña a los estudiantes y da atajos. Tambo, el oso de anteojos, acompaña a los docentes y avisa cuando algo no se puede deshacer.',
    `<div class="guias"><div style="background:${COLORES.estudiante[1]}"><img src="${img('piki-640.webp')}"><p><b>Soy Piki.</b> Soy una vizcacha: curiosa y rápida. Te doy <b>atajos y buenos consejos</b>. En AYNI acompaño a los estudiantes.</p></div><div style="background:${COLORES.docente[1]}"><img src="${img('tambo-640.webp')}"><p><b>Soy Tambo.</b> Soy un oso de anteojos: miro con calma. Te aviso cuando algo <b>no se puede deshacer</b>. En AYNI acompaño a los docentes.</p></div></div>`,
  ],
  camino: [
    'Orden para preparar el año: periodo y bimestres, docentes, aulas y tutores, asignaturas, cursos y horarios, estudiantes y matrículas.',
    pasos([
      ['Periodo', 'El año y sus cuatro bimestres'],
      ['Docentes', 'Con su cuenta de acceso'],
      ['Aulas', 'Grado, sección, cupos y tutor'],
      ['Asignaturas', 'En qué grados y cuántas horas'],
      ['Cursos y horario', 'Quién enseña, dónde y a qué hora'],
      ['Estudiantes', 'Registro y matrícula'],
    ]),
  ],
  cierre: [
    'Una semana antes, avisar; tres días antes, revisar pendientes; el último día, comprobar que todo esté publicado; después, descargar el consolidado.',
    pasos([
      ['Una semana antes', 'Los docentes reciben un aviso. Recuérdales la fecha en persona.'],
      ['Tres días antes', 'Mira el avance en tu inicio y busca a quien le falten notas o asistencias.'],
      ['El último día', 'Comprueba que los promedios de todos los cursos estén publicados.'],
      ['Al día siguiente', 'El bimestre ya cerró solo. Descarga el consolidado de cada aula en Reportes.'],
    ]),
  ],
  vence: [
    'Al vencer el plan hay 40 días calendario para consultar y exportar; se avisa por correo 7 días y 1 día antes; después el espacio se elimina.',
    pasos([
      ['Vence el plan', 'Puedes consultar y exportar tus datos, pero no editarlos.'],
      ['Tienes 40 días', 'Son días calendario. Renueva cuando quieras y todo vuelve a funcionar.'],
      ['Te avisamos', 'Llega un correo 7 días antes y otro 1 día antes de la eliminación.'],
      ['Se elimina', 'Al terminar el plazo, el espacio se borra y no se puede recuperar.'],
    ]),
  ],
  tarjetas: [
    'Cuatro tarjetas de repaso: estudiante, docente, tutor y administración. Resumen los pasos de los capítulos 2, 3, 4 y 5.',
    `<div class="tarjetas">${tarjeta('estudiante', 'Estudiante', [
      'Abre **Inicio** y mira qué vence primero.',
      'Descarga el material y resuelve.',
      'Guarda tu trabajo en **PDF**, de hasta 10 MB.',
      'Revisa el archivo y pulsa **Entregar actividad**.',
      'Mira la campana: ahí llegan tus notas.',
      '¿Dudas? Habla con tu tutor o tutora.',
    ])}${tarjeta('docente', 'Docente', [
      '**Cada clase:** pasa lista y pulsa **Guardar asistencia**.',
      '**Cada semana:** califica lo que venció.',
      '**Cuando ocurra:** registra la incidencia con hechos.',
      '**Al terminar el bimestre:** revisa y pulsa **Publicar promedios**.',
      '**Antes del cierre:** corrige lo que falte. Después ya no se puede.',
    ])}${tarjeta('todos', 'Tutor o tutora', [
      'Abre **Alertas** y empieza por las de nivel alto.',
      'Lee los motivos y la **ficha 360°**.',
      'Conversa antes de suponer.',
      'Anota lo que hiciste en **Registrar intervención**.',
      'Vuelve a mirar en una o dos semanas.',
      'Cierra la alerta y explica por qué.',
    ])}${tarjeta('admin', 'Administración', [
      'Revisa cada mañana **Necesitan su atención**.',
      '**¿Alguien no entra?** Usuarios, **Ver**, desbloquear y contraseña temporal.',
      'Entrega las contraseñas en persona.',
      'Descarga las credenciales al importar: salen una sola vez.',
      'Antes del cierre, mira el avance del bimestre.',
    ])}</div>`,
  ],
})

/** @returns {{ html: string, word: string, laminas: Map<string,string>, errores: string[] }} */
export function manualUsuario(texto, { capturas, img, imagenPara }) {
  const errores = []
  const laminas = new Map() // nombre → HTML que en Word va como imagen
  const html = []
  const word = []
  const indice = []
  const B = bloques(img)
  const lineas = texto.replace(/\r\n/g, '\n').split('\n')
  let n = 0
  let cap = null
  let i = 0

  const lamina = (contenido, alt, conPie) => {
    const nombre = `lamina-${laminas.size + 1}`
    laminas.set(nombre, `<div class="cap" style="${variables(cap?.rol)}">${contenido}</div>`)
    // Con algo detrás de la imagen, pandoc no le pone pie
    word.push(`![${alt}](${imagenPara(nombre)}){width=17cm}${conPie ? '' : '\\'}`, '')
  }

  const captura = (ref, op, enPar) => {
    const ruta = join(capturas, `${ref}.png`)
    if (!existsSync(ruta)) {
      errores.push(`falta la captura ${ref}.png`)
      return ''
    }
    const { ancho, alto } = tamano(ruta)
    const celular = ref.startsWith('celular/')
    const escala = ancho / (celular ? ancho : ANCHO)
    const desde = Number(op.desde ?? 0)
    const altoTotal = alto / escala
    const hasta = Math.min(Number(op.hasta ?? (celular ? ancho * 2.03 : enPar ? 780 : 1640)), altoTotal)
    const base = celular ? ancho : ANCHO
    const marcas = (op.marcas ?? '').split(' ').filter(Boolean)
    const puntos = marcas.map((m, k) => {
      const [x, y] = m.split(',').map(Number)
      if (!(x >= 0 && x <= base && y >= desde && y <= hasta)) errores.push(`${ref}: la marca ${k + 1} queda fuera`)
      return `<i style="left:${((x / base) * 100).toFixed(2)}%;top:${(((y - desde) / (hasta - desde)) * 100).toFixed(2)}%">${k + 1}</i>`
    })
    const src = pathToFileURL(ruta).href
    const razon = (hasta - desde) / base
    const cuadro = `<div class="pantalla" style="aspect-ratio:${base}/${Math.round(hasta - desde)}"><img src="${src}" style="top:${((-desde / (hasta - desde)) * 100).toFixed(2)}%">${puntos.join('')}</div>`
    if (celular) return `<div class="movil">${cuadro}</div>`
    // Ninguna captura pasa de 165 mm de alto
    const mm = enPar ? '' : `width:${Math.min(174, 165 / razon).toFixed(0)}mm`
    return `<div class="ventana" style="${mm}"><div class="barra"><b></b><b></b><b></b><span>AYNI</span></div>${cuadro}</div>`
  }

  const opciones = (t) =>
    Object.fromEntries([...(t ?? '').matchAll(/([\w-]+)=(?:"([^"]*)"|(\S+))/g)].map((m) => [m[1], m[2] ?? m[3]]))
  const variables = (rol = 'todos') => `--c:${COLORES[rol][0]};--f:${COLORES[rol][1]};--b:${COLORES[rol][2]}`
  const mascotas = (cual) =>
    ({ piki: ['piki'], tambo: ['tambo'], ambos: ['piki', 'tambo'] })[cual]
      ?.map((m) => `<img src="${img(`${m}-640.webp`)}">`)
      .join('') ?? ''

  while (i < lineas.length) {
    const l = lineas[i]
    let m

    if ((m = l.match(/^# (.+?) \{(.+)\}$/))) {
      const op = opciones(m[2])
      const sinNumero = m[2].includes('sin-numero')
      if (cap) html.push('</section>')
      cap = { titulo: m[1], rol: op.rol, numero: sinNumero ? '' : ++n }
      const ancla = id(cap.titulo)
      indice.push({ nivel: 1, ancla, ...cap })
      const clase = sinNumero ? 'intro' : `cap${n}`
      html.push(`<section class="cap" style="${variables(cap.rol)};page:${clase}">`)
      if (sinNumero) {
        html.push(`<h1 id="${ancla}" class="suelto">${cap.titulo}</h1>`)
        word.push(SALTO, `# ${cap.titulo}`, '')
        i++
        continue
      }
      // Hoja de apertura: lo que hay hasta "Aprenderás:" o el primer apartado
      const previo = []
      let aprender = []
      for (i++; i < lineas.length && !/^(## |\{\{|> )/.test(lineas[i]); i++) {
        if (lineas[i].startsWith('Aprenderás:'))
          aprender = lineas[i]
            .slice(11)
            .split(';')
            .map((s) => s.trim())
        else if (lineas[i].trim()) previo.push(lineas[i])
      }
      const lista = aprender.length
        ? `<div class="aprender"><b>En este capítulo aprenderás</b><ul>${aprender.map((a) => `<li>${a}</li>`).join('')}</ul></div>`
        : ''
      html.push(
        `<div class="apertura"><div class="num">${n}</div><h1 id="${ancla}">${cap.titulo}</h1><p class="lema">${enLinea(previo.join(' '))}</p>${lista}<div class="amigos">${mascotas(op.mascota)}</div><img class="suelo" src="${img('cesped-1600.webp')}"></div>`,
      )
      word.push(SALTO, `# ${n}. ${cap.titulo}`, '')
      lamina(
        `<div class="franja"><p>${enLinea(previo.join(' '))}</p><div>${mascotas(op.mascota)}</div></div>`,
        `Capítulo ${n}: ${cap.titulo}`,
      )
      if (aprender.length) word.push('**En este capítulo aprenderás**', '', ...aprender.map((a) => `- ${a}`), '')
      continue
    }

    if ((m = l.match(/^(##|###) (.+)$/))) {
      const ancla = `${id(cap.titulo)}-${id(m[2])}`
      if (m[1] === '##') indice.push({ nivel: 2, ancla, titulo: m[2] })
      html.push(`<h${m[1].length} id="${ancla}">${m[2]}</h${m[1].length}>`)
      word.push(l, '')
    } else if ((m = l.match(/^!!(par)?\(([^)]+)\)(?:\{(.+?)\})? (.+)$/))) {
      const op = opciones(m[3])
      const refs = m[2].split('|')
      const leyenda = []
      while (lineas[i + 1]?.startsWith('+ ')) leyenda.push(lineas[++i].slice(2))
      const cuantas = (op.marcas ?? '').split(' ').filter(Boolean).length
      if (cuantas !== leyenda.length) errores.push(`${m[2]}: ${cuantas} marcas y ${leyenda.length} explicaciones`)
      const cuadros = `<div class="${m[1] ? 'par' : 'una'}">${refs.map((r) => captura(r, op, Boolean(m[1]))).join('')}</div>`
      const ol = leyenda.length
        ? `<ol class="leyenda">${leyenda.map((t) => `<li>${enLinea(t)}</li>`).join('')}</ol>`
        : ''
      html.push(`<div class="junto"><figure>${cuadros}<figcaption>${enLinea(m[4])}</figcaption></figure>${ol}</div>`)
      lamina(cuadros, m[4], true)
      leyenda.forEach((t, k) =>
        word.push('::: {custom-style="Marca"}', `[\u00a0${k + 1}\u00a0]{custom-style="Bolita"} ${t}`, ':::', ''),
      )
    } else if ((m = l.match(/^> (Piki|Tambo|Nota): (.+)$/))) {
      const [, quien, dice] = m
      const rotulo = { Piki: 'Consejo de Piki', Tambo: 'Ojo, dice Tambo', Nota: 'Para tener en cuenta' }[quien]
      const cara = quien === 'Nota' ? '' : `<img src="${img(`${quien.toLowerCase()}-360.webp`)}">`
      html.push(`<div class="globo ${quien.toLowerCase()}">${cara}<p><b>${rotulo}</b>${enLinea(dice)}</p></div>`)
      word.push(`::: {custom-style="${quien === 'Tambo' ? 'Aviso' : 'Consejo'}"}`, `**${rotulo}.** ${dice}`, ':::', '')
    } else if (l.startsWith('P: ')) {
      const r = lineas[++i].replace(/^R: /, '')
      html.push(`<div class="duda"><b>${enLinea(l.slice(3))}</b><p>${enLinea(r)}</p></div>`)
      word.push('::: {custom-style="Pregunta"}', l.slice(3), ':::', '', '::: {custom-style="Respuesta"}', r, ':::', '')
    } else if ((m = l.match(/^\{\{(\w+)\}\}$/))) {
      const [alt, contenido] = B[m[1]]
      html.push(contenido)
      lamina(contenido, alt)
    } else if (/^\d+\. /.test(l)) {
      const items = [l]
      while (/^\d+\. /.test(lineas[i + 1] ?? '')) items.push(lineas[++i])
      html.push(
        `<ol class="pasos">${items.map((t) => `<li><span>${enLinea(t.replace(/^\d+\. /, ''))}</span></li>`).join('')}</ol>`,
      )
      word.push(...items, '')
    } else if (l.startsWith('- ')) {
      const items = [l]
      while (lineas[i + 1]?.startsWith('- ')) items.push(lineas[++i])
      html.push(`<ul>${items.map((t) => `<li>${enLinea(t.slice(2))}</li>`).join('')}</ul>`)
      word.push(...items, '')
    } else if (l.startsWith('|')) {
      const filas = [l]
      while (lineas[i + 1]?.startsWith('|')) filas.push(lineas[++i])
      const celdas = filas
        .filter((_, k) => k !== 1)
        .map((f) =>
          f
            .split('|')
            .slice(1, -1)
            .map((c) => enLinea(c.trim())),
        )
      html.push(
        `<table><thead><tr>${celdas[0].map((c) => `<th>${c}</th>`).join('')}</tr></thead><tbody>${celdas
          .slice(1)
          .map((f) => `<tr>${f.map((c) => `<td>${c}</td>`).join('')}</tr>`)
          .join('')}</tbody></table>`,
      )
      word.push(...filas, '')
    } else if (l.trim()) {
      // La frase que presenta una captura, una lista o una tabla no se separa de ella
      html.push(`<p${/^(!!|\||\d+\. |- |\{\{)/.test(lineas[i + 2] ?? '') ? ' class="presenta"' : ''}>${enLinea(l)}</p>`)
      word.push(l, '')
    }
    i++
  }
  html.push('</section>')

  const paginas = indice
    .filter((x) => x.nivel === 1 && x.numero)
    .map(
      (x) =>
        `@page cap${x.numero} { @bottom-left { content: "${x.numero} · ${x.titulo}"; color: ${COLORES[x.rol][0]}; } }`,
    )
    .join('\n')
  return { html: html.join('\n'), word: word.join('\n'), laminas, errores, indice, paginas, COLORES }
}

export const ESTILO = `
:root { --c: #2c6a4c; --f: #edf5ee; --b: #c9e0cd; }
* { box-sizing: border-box; }
body { font-family: 'Nunito Sans Variable', 'Noto Sans', Arial, sans-serif; font-size: 10.6pt; line-height: 1.5; color: #2b3437; margin: 0; }
h1, h2, h3, h4 { line-height: 1.15; break-after: avoid; margin: 0; font-weight: 850; }
h1.suelto { font-size: 30pt; color: var(--c); margin-bottom: 14pt; }
h2 { font-size: 17pt; color: var(--c); margin: 22pt 0 7pt; }
h3 { font-size: 12.5pt; color: #2b3437; margin: 15pt 0 5pt; }
p { margin: 0 0 7pt; orphans: 3; widows: 3; }
ul { margin: 0 0 8pt; padding-left: 15pt; } li { margin: 2pt 0; } li::marker { color: var(--c); }
code { font-family: inherit; font-weight: 700; background: var(--f); border-radius: 3pt; padding: 0 3pt; }
pre { background: #f6f3ef; border-radius: 6pt; padding: 7pt 9pt; white-space: pre-wrap; font-size: 9pt; } pre code { padding: 0; background: none; font: 9pt Consolas, 'Liberation Mono', monospace; }
a { color: var(--c); }
.cap { break-before: page; }
table { border-collapse: separate; border-spacing: 0; width: 100%; margin: 8pt 0 12pt; font-size: 9.7pt; }
table, .junto { break-inside: avoid; } .presenta { break-after: avoid; } .apertura + h2 { margin-top: 0; }
th { background: var(--c); color: #fff; text-align: left; padding: 5pt 8pt; font-weight: 750; }
th:first-child { border-radius: 6pt 0 0 0; } th:last-child { border-radius: 0 6pt 0 0; }
td { padding: 5pt 8pt; vertical-align: top; border-bottom: .75pt solid var(--b); }
tbody tr:nth-child(even) td { background: var(--f); }
.apertura { position: relative; height: 296mm; margin: 0; background: var(--f); padding: 34mm 22mm 0; overflow: hidden; break-after: page; }
.apertura .num { font-size: 120pt; font-weight: 900; line-height: .8; color: var(--c); }
.apertura h1 { font-size: 38pt; margin: 12mm 0 4mm; color: #2b3437; }
.apertura .lema { font-size: 15pt; max-width: 135mm; line-height: 1.4; }
.aprender { background: #fff; border-radius: 10pt; padding: 12pt 16pt; margin-top: 9mm; max-width: 118mm; font-size: 11pt; }
.aprender b { color: var(--c); } .aprender ul { margin: 5pt 0 0; }
.apertura .amigos { position: absolute; right: 16mm; bottom: 26mm; display: flex; align-items: flex-end; gap: 4mm; z-index: 1; }
.apertura .amigos img { height: 74mm; } .apertura .amigos img + img { height: 82mm; }
.apertura .suelo { position: absolute; left: 0; bottom: 0; width: 100%; }
figure { margin: 10pt 0 8pt; break-inside: avoid; }
figcaption { text-align: center; font-size: 9pt; color: #5d686c; margin-top: 5pt; break-before: avoid; }
.ventana { max-width: 100%; margin: 0 auto; border: 1pt solid #d8d3cd; border-radius: 8pt; overflow: hidden; background: #fff; }
.barra { height: 15pt; background: #efebe6; display: flex; align-items: center; gap: 3.5pt; padding: 0 7pt; }
.barra b { width: 5.5pt; height: 5.5pt; border-radius: 50%; background: #cdc6be; }
.barra span { margin-left: 8pt; background: #fff; border-radius: 6pt; font-size: 6.5pt; line-height: 9.5pt; padding: 0 60pt 0 7pt; color: #7b8488; }
.pantalla { position: relative; overflow: hidden; }
.pantalla img { position: absolute; left: 0; width: 100%; }
.pantalla i { position: absolute; transform: translate(-60%, -35%); width: 15pt; height: 15pt; border-radius: 50%; background: var(--c); color: #fff; font: 800 9pt/15pt 'Nunito Sans Variable', Arial, sans-serif; text-align: center; box-shadow: 0 0 0 1.8pt #fff, 0 1pt 4pt 1.5pt #0006; }
.par { display: flex; gap: 12pt; justify-content: center; align-items: flex-start; }
.par .ventana { flex: 1; margin: 0; }
.movil { width: 47mm; border: 3pt solid #2b3437; border-radius: 13pt; overflow: hidden; background: #fff; }
ol.leyenda, ol.pasos { list-style: none; padding: 0; counter-reset: n; }
ol.leyenda { columns: 2; column-gap: 16pt; margin: 6pt 0 12pt; font-size: 10pt; line-height: 1.4; }
ol.leyenda li, ol.pasos li { counter-increment: n; position: relative; break-inside: avoid; }
ol.leyenda li { padding: 1pt 0 5pt 22pt; margin: 0; }
ol.leyenda li::before, ol.pasos li::before { content: counter(n); position: absolute; left: 0; border-radius: 50%; text-align: center; font-weight: 800; }
ol.leyenda li::before { top: 1pt; width: 15pt; height: 15pt; line-height: 15pt; background: var(--c); color: #fff; font-size: 9pt; }
ol.pasos { margin: 8pt 0 12pt; break-inside: avoid; }
ol.pasos li { padding: 2pt 0 8pt 32pt; margin: 0; }
ol.pasos li::before { top: 0; width: 21pt; height: 21pt; line-height: 21pt; background: var(--b); color: var(--c); font-size: 11.5pt; }
.globo { display: flex; gap: 11pt; align-items: center; border-radius: 12pt; padding: 9pt 14pt; margin: 11pt 0; break-inside: avoid; background: #eef4f0; }
.globo img { width: 46pt; flex: none; } .globo p { margin: 0; } .globo p b:first-child { display: block; color: #2c6a4c; }
.globo.piki { background: #fdf0dc; } .globo.piki p b:first-child { color: #8f4a12; }
.globo.tambo { background: #e4f1f3; } .globo.tambo p b:first-child { color: #14596a; }
.duda { break-inside: avoid; margin: 0 0 9pt; } .duda > b { color: var(--c); } .duda p { margin: 1pt 0 0; }
.guias { display: flex; gap: 10pt; margin: 8pt 0; } .guias div { flex: 1; border-radius: 12pt; padding: 12pt; text-align: center; }
.guias img { height: 92pt; } .guias p { margin: 6pt 0 0; font-size: 10pt; }
.camino { display: grid; grid-template-columns: repeat(auto-fit, minmax(38mm, 1fr)); gap: 9pt; margin: 14pt 0 12pt; }
.camino:has(> :nth-child(5)) { grid-template-columns: repeat(3, 1fr); }
.camino > div { background: var(--f); border-radius: 10pt; padding: 15pt 10pt 10pt; position: relative; font-size: 9.6pt; line-height: 1.4; break-inside: avoid; }
.camino i { position: absolute; top: -8pt; left: 10pt; width: 18pt; height: 18pt; line-height: 18pt; border-radius: 50%; background: var(--c); color: #fff; font-style: normal; font-weight: 800; text-align: center; font-size: 10pt; }
.camino b { display: block; font-size: 11pt; color: var(--c); }
.tarjetas { margin-bottom: 12pt; display: grid; grid-template-columns: 1fr 1fr; gap: 0; }
.tarjeta { border: 1pt dashed #a9a39c; padding: 12pt 14pt; min-height: 92mm; background: var(--f); break-inside: avoid; font-size: 10pt; }
.tarjeta h4 { font-size: 15pt; color: var(--c); margin-bottom: 7pt; } .tarjeta ol { margin: 0; padding-left: 16pt; } .tarjeta li { margin: 4pt 0; }
.franja { overflow: hidden; background: var(--f); border-radius: 14pt; height: 48mm; display: flex; align-items: flex-end; justify-content: space-between; padding: 0 10mm; }
.franja p { font-size: 16pt; line-height: 1.35; max-width: 92mm; margin: 0; align-self: center; color: var(--c); font-weight: 700; } .franja > div { white-space: nowrap; } .franja img { height: 42mm; margin-left: 3mm; display: inline-block; vertical-align: bottom; }
.portada { page: portada; position: relative; height: 296mm; overflow: hidden; background: #fffaf3; text-align: center; padding-top: 26mm; break-after: page; }
.portada .logo { height: 25mm; }
.portada h1 { font-size: 46pt; color: #a3492a; margin-top: 11mm; font-weight: 900; } .portada h2 { font-size: 16pt; color: #2c6a4c; margin: 4mm auto 0; font-weight: 700; max-width: 130mm; }
.portada .colinas { position: absolute; left: 50%; bottom: -16mm; height: 142mm; transform: translateX(-50%); }
.portada .amigos { position: absolute; left: 0; right: 0; bottom: 17mm; display: flex; justify-content: center; align-items: flex-end; gap: 8mm; }
.portada .amigos img { height: 80mm; } .portada .amigos img + img { height: 90mm; }
.portada .pie { position: absolute; left: 0; right: 0; bottom: 7mm; color: #fff; font-weight: 700; font-size: 10.5pt; text-shadow: 0 0 5pt #5a2410, 0 0 3pt #5a2410; }
.indice { page: intro; break-after: page; } .indice h1 { font-size: 30pt; color: #2c6a4c; margin-bottom: 10pt; }
.indice .grupo { columns: 2; column-gap: 20pt; }
.indice .bloque { break-inside: avoid-column; margin-bottom: 9pt; }
.indice a { display: flex; gap: 6pt; text-decoration: none; color: #2b3437; font-size: 9.6pt; line-height: 1.5; padding-left: 21pt; }
.indice a span { margin-left: auto; font-variant-numeric: tabular-nums; }
.indice a.n1 { font-weight: 800; font-size: 11.5pt; color: var(--c); padding-left: 0; border-bottom: 1pt solid var(--b); margin-bottom: 2pt; } .indice a.n1 i { font-style: normal; width: 15pt; }
@page { size: A4; margin: 17mm 18mm 19mm; @bottom-right { content: counter(page); font: 700 9.5pt 'Nunito Sans Variable', Arial, sans-serif; color: #5d686c; } @bottom-left { content: "AYNI"; font: 700 8.5pt 'Nunito Sans Variable', Arial, sans-serif; color: #5d686c; } }
@page portada { margin: 0; @bottom-right { content: none; } @bottom-left { content: none; } }
@page apertura { margin: 0; @bottom-right { content: none; } @bottom-left { content: none; } }
.apertura { page: apertura; }
`

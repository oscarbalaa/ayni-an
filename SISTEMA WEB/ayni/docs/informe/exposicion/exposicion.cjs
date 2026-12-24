// Arma la exposición final de 20 minutos. Uso: node exposicion.cjs salida.pptx (requiere pptxgenjs y apply_theme.js; ver README)
const path = require('node:path');
const fs = require('node:fs');
const M = process.env.AYNI_NODE ?? '';
const pptx = require(M ? path.join(M, 'node_modules/pptxgenjs') : 'pptxgenjs');
const { applyTheme } = require(M ? path.join(M, 'apply_theme.js') : './apply_theme.js');
const RAIZ = path.join(__dirname, '../../..');
const CAP = path.join(RAIZ, 'docs/manual/capturas/pc');
const DIA = path.join(RAIZ, 'docs/informe/diagramas');
const THEME = { name: 'AYNI', headFontFace: 'Calibri', bodyFontFace: 'Calibri',
  colors: { dk1: '263238', lt1: 'FFFFFF', dk2: '1F4D3A', lt2: 'EEF4F0', accent1: '2F6B4F', accent2: 'C65D3A', accent3: 'F2C14E', accent4: '2A9D8F', accent5: '6E4B6B', accent6: '7FA58A', hlink: '1D5D90', folHlink: '6E4B6B' } };
const p = new pptx();
p.layout = 'LAYOUT_WIDE';
p.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
p.title = 'AYNI: exposición final'; p.author = 'Grupo 02';
const C = p.SchemeColor;
const pie = (color) => ({ x: 12.3, y: 6.95, w: 0.6, h: 0.3, fontSize: 11, color, align: 'right' });
p.defineSlideMaster({ title: 'Oscura', background: { color: C.text2 }, objects: [
  { placeholder: { options: { name: 'title', type: 'title', x: 0.7, y: 2.1, w: 7.2, h: 1.7, fontSize: 48, bold: true, color: C.background1, valign: 'bottom', align: 'left', margin: 0 }, text: '' } },
  { placeholder: { options: { name: 'body', type: 'body', x: 0.7, y: 4.0, w: 7.2, h: 1.6, fontSize: 22, color: C.background2, valign: 'top', margin: 0 }, text: '' } }] });
p.defineSlideMaster({ title: 'Contenido', background: { color: C.background1 }, slideNumber: pie(C.accent6), objects: [
  { placeholder: { options: { name: 'title', type: 'title', x: 0.6, y: 0.4, w: 12.1, h: 0.85, fontSize: 36, bold: true, color: C.text2, valign: 'middle', align: 'left', margin: 0 }, text: '' } }] });

const nueva = (seccion, titulo, notas, masterName = 'Contenido') => { const s = p.addSlide({ masterName, sectionTitle: seccion }); s.addText(titulo, { placeholder: 'title' }); s.addNotes(notas); return s; };
const t = (s, texto, o) => s.addText(texto, { isTextBox: true, margin: 0, color: C.text1, fontSize: 16, valign: 'top', ...o });
const caja = (s, x, y, w, h, fill = C.background2) => s.addShape(p.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.12, fill: { color: fill }, line: { type: 'none' } });
const ficha = (s, x, y, w, h, n, titulo, texto, color = C.accent1) => { caja(s, x, y, w, h);
  s.addText(String(n), { shape: p.ShapeType.ellipse, x: x + 0.25, y: y + 0.25, w: 0.55, h: 0.55, fill: { color }, color: C.background1, bold: true, fontSize: 18, align: 'center', valign: 'middle', margin: 0 });
  t(s, titulo, { x: x + 0.95, y: y + 0.25, w: w - 1.15, h: 0.55, fontSize: 20, bold: true, valign: 'middle' });
  t(s, texto, { x: x + 0.25, y: y + 0.98, w: w - 0.5, h: h - 1.15, fontSize: 16 }); };
const pantalla = (s, archivo, x, y, w, h, alt) => { const ruta = path.join(CAP, archivo); if (!fs.existsSync(ruta)) { caja(s, x, y, w, h); t(s, `Falta la captura ${archivo}`, { x, y: y + h / 2, w, h: 0.4, align: 'center' }); console.warn('Falta', archivo); return; }
  const b = fs.readFileSync(ruta), a = b.readUInt32BE(16), al = b.readUInt32BE(20);
  // Recorta por abajo las capturas de página completa
  const visible = Math.min(al, a * h / w);
  s.addImage({ path: ruta, x, y, w, h: w * al / a, sizing: { type: 'crop', x: 0, y: 0, w, h: w * visible / a }, altText: alt }); };

p.addSection({ title: 'El problema y la oferta' });
let s = p.addSlide({ masterName: 'Oscura', sectionTitle: 'El problema y la oferta' });
s.addText('AYNI avisa antes de que el bimestre termine', { placeholder: 'title' });
s.addText('Gestión académica con alertas explicadas para colegios\nGrupo 02 · Aplicaciones en la Nube · UNS', { placeholder: 'body' });
s.addImage({ path: path.join(__dirname, 'mascotas.png'), x: 8.3, y: 1.6, w: 4.3, h: 4.3, sizing: { type: 'contain', w: 4.3, h: 4.3 }, altText: 'Piki y Tambo, las mascotas de AYNI' });
s.addNotes('0:00 a 0:30 · SOFÍA\n\nBuenos días. Somos el Grupo 02 y esto es AYNI. Ayni significa ayuda mutua en quechua. En veinte minutos vamos a ver por qué un colegio lo necesita, cómo funciona en vivo y cuánto cuesta.');

s = nueva('El problema y la oferta', 'El colegio tiene los datos, pero los junta tarde', '0:30 a 1:45 · SOFÍA\n\nPensemos en un estudiante. En la semana 3 empieza a faltar. En la semana 5 baja en Matemática. En la semana 7 lo llaman a Dirección. Tres personas distintas lo saben, en tres registros distintos. El tutor lo ve completo en la entrega de libretas, cuando ya no puede hacer nada.\n\nEl problema no es la falta de datos: es que nadie los junta a tiempo.');
[['Semana 3', 'Empieza a faltar', 'Lo sabe quien toma asistencia'], ['Semana 5', 'Baja en Matemática', 'Lo sabe el docente del curso'], ['Semana 7', 'Va a Dirección', 'Lo sabe la Dirección'], ['Semana 9', 'Libreta de notas', 'Recién aquí lo ve el tutor']].forEach(([a, b, c], i) => { const x = 0.6 + i * 3.07, fin = i === 3; caja(s, x, 2.0, 2.87, 2.9, fin ? C.accent2 : C.background2); const color = fin ? C.background1 : C.text1;
  t(s, a, { x: x + 0.25, y: 2.25, w: 2.4, h: 0.4, fontSize: 18, bold: true, color: fin ? C.background1 : C.accent1 }); t(s, b, { x: x + 0.25, y: 2.75, w: 2.4, h: 0.85, fontSize: 24, bold: true, color }); t(s, c, { x: x + 0.25, y: 3.75, w: 2.4, h: 0.8, fontSize: 16, color }); });
t(s, 'Ejemplo ilustrativo', { x: 0.6, y: 5.1, w: 5, h: 0.3, fontSize: 12, italic: true });

s = nueva('El problema y la oferta', 'AYNI une las señales y le dice al tutor por qué', '1:45 a 2:45 · SOFÍA\n\nAYNI reúne asistencia, notas, entregas, conducta y llamadas a Dirección. En las semanas 3, 5 y 7 una inteligencia artificial estima el riesgo. Lo importante: no da solo un número, muestra los factores. Y no decide: el tutor revisa, conversa y deja registrado qué hizo.\n\nEl resultado no es un reporte más. Es una lista corta de a quién atender primero.');
ficha(s, 0.6, 1.6, 4.6, 1.55, 1, 'Reúne', 'Notas, asistencia, conducta y Dirección');
ficha(s, 0.6, 3.35, 4.6, 1.55, 2, 'Avisa y explica', 'En las semanas 3, 5 y 7, con sus factores', C.accent2);
ficha(s, 0.6, 5.1, 4.6, 1.55, 3, 'Acompaña', 'El tutor interviene y queda el registro', C.accent4);
pantalla(s, '51-admin-detalle-alerta.png', 5.5, 1.6, 7.2, 5.05, 'Detalle de una alerta con los factores de riesgo');

s = nueva('El problema y la oferta', 'Para colegios privados de 40 a 1 200 estudiantes', '2:45 a 4:30 · SOFÍA\n\nNuestro nicho son los colegios privados pequeños y medianos, que no tienen un área de sistemas. Empezamos por Nuevo Chimbote, con un colegio piloto.\n\nPueden probar gratis con un aula de 40 estudiantes. El plan Académico, el recomendado, cuesta 449 soles al mes con IGV: con 450 estudiantes es un sol por estudiante. Todos los planes tienen las mismas funciones; cambia la capacidad.\n\nEstos planes existen solo en la versión Cloud. El pago de hoy es una simulación académica.');
const cab = (x) => ({ text: x, options: { bold: true, color: C.background1, fill: { color: C.accent1 }, align: 'center' } });
s.addTable([[cab(''), cab('Gratis'), cab('Esencial'), cab('Académico'), cab('Institucional')],
  ...[['Precio al mes, con IGV', 'S/ 0', 'S/ 199', 'S/ 449', 'S/ 899'], ['Estudiantes', '40 en un aula', '120', '600', '1 200'], ['Archivos', '0,5 GB', '5 GB', '20 GB', '60 GB'], ['Predicciones al mes', '40', '600', '3 000', '6 000']].map((f, i) => f.map((x, j) => ({ text: x, options: { bold: j === 0 || i === 0 || j === 3, align: j ? 'center' : 'left', fontSize: i === 0 && j ? 24 : 17, fill: { color: j === 3 ? C.background2 : C.background1 } } })))],
  { x: 0.6, y: 1.7, w: 12.1, colW: [3.3, 2.2, 2.2, 2.2, 2.2], rowH: [0.55, 0.9, 0.7, 0.7, 0.7], fontSize: 17, color: C.text1, valign: 'middle', border: { type: 'solid', pt: 0.75, color: 'D5DAD7' } });
t(s, 'Con 450 estudiantes, el plan Académico cuesta S/ 1 por estudiante al mes', { x: 0.6, y: 5.75, w: 12.1, h: 0.6, fontSize: 22, bold: true, color: C.accent2 });

p.addSection({ title: 'En vivo' });
s = nueva('En vivo', 'Un producto, dos formas de tenerlo', '4:30 a 6:00 · OSCAR\n\nEs el mismo código con dos formas de instalarlo. La web es para un colegio que quiere su propio servidor: cuesta poco y es predecible, pero si el servidor se cae, se cae todo. La Cloud atiende a varios colegios y cobra por plan. Es multicloud: Google Cloud ejecuta el sistema y AWS guarda los archivos.\n\nAhora las vamos a ver funcionando: primero la web y luego la Cloud.');
s.addTable([[cab(''), cab('Web: un VPS'), cab('Cloud: Google Cloud y AWS')],
  ...[['Para quién', 'Un colegio con servidor propio', 'Varios colegios, cada uno con sus datos separados'], ['Planes y pagos', 'No tiene', 'Cuatro planes, con pago simulado'], ['Si crece el uso', 'Se cambia el servidor a mano', 'Google agrega instancias sin cambiar nada'], ['Archivos', 'Disco del servidor', 'Amazon S3, en AWS'], ['Si algo falla', 'Se detiene todo', 'Sin AWS no hay archivos, pero las notas y alertas siguen'], ['Costo estimado', '6,49 USD al mes', '≈ 11,50 USD al mes entre las dos nubes']].map((f) => f.map((x, j) => ({ text: x, options: { bold: j === 0 } })))],
  { x: 0.6, y: 1.6, w: 12.1, colW: [2.7, 4.4, 5.0], rowH: 0.68, fontSize: 18, color: C.text1, valign: 'middle', border: { type: 'solid', pt: 0.75, color: 'D5DAD7' } });

const demo = (titulo, notas, pasos, img, alt, color) => { const d = nueva('En vivo', titulo, notas); pasos.forEach((x, i) => { const y = 1.65 + i * 0.98;
  d.addText(String(i + 1), { shape: p.ShapeType.ellipse, x: 0.6, y, w: 0.6, h: 0.6, fill: { color }, color: C.background1, bold: true, fontSize: 20, align: 'center', valign: 'middle', margin: 0 }); t(d, x, { x: 1.4, y, w: 4.0, h: 0.8, fontSize: 18 }); });
  pantalla(d, img, 5.7, 1.6, 7.0, 5.1, alt); };
demo('En vivo: del aula a la alerta', '6:00 a 9:30 · SEBASTIÁN · LAPTOP 1, VERSIÓN WEB (sesiones ya abiertas en 3 pestañas)\n\n6:00 Docente: marca una falta y guarda la clase como definitiva.\n7:00 Administrador: registra una llamada a Dirección de ese estudiante.\n7:45 Panel de riesgo: Recalcular. Señalar el modelo de IA y la fecha.\n8:20 Abrir la alerta: leer dos factores en voz alta.\n8:50 Registrar una intervención.\n9:15 Decir: la petición pasó por tres servicios: académico, IA y base de datos.\n\nPLAN B: si algo no carga en 10 segundos, seguir con la captura de esta diapositiva.', ['El docente guarda la asistencia', 'Se registra una llamada a Dirección', 'La IA recalcula el riesgo', 'La alerta muestra sus factores', 'El tutor registra qué hizo'], '48-admin-panel-riesgo.png', 'Panel de riesgo académico', C.accent1);
demo('En vivo: contratar y usar AYNI Cloud', '9:30 a 12:30 · JOSÉ · VERSIÓN CLOUD\n\n9:30 Portada con los planes. Pulsar Contratar en Esencial.\n10:00 Llenar los datos (están copiados en un bloc de notas).\n10:40 Pasarela: mostrar que no se puede escribir una tarjeta. Pagar. Decir: la solicitud llega al correo del administrador de AYNI; él la acepta y el colegio recibe el enlace para crear su contraseña.\n11:10 Pasar a la pestaña del Colegio Demo AYNI, con la sesión ya abierta.\n11:30 Planes y suscripción: mostrar cuánto usa de su plan.\n12:00 Subir el logo y decir: estamos en Google Cloud y este archivo acaba de quedar en Amazon S3.\n\nPLAN B: seguir en la versión Cloud encendida en la laptop.', ['Elige un plan', 'Paga en la pasarela simulada', 'Entra al Colegio Demo AYNI', 'Revisa cuánto usa de su plan', 'Sube su logo: queda en Amazon S3'], '60-cloud-planes.png', 'Portada de la versión Cloud con los planes', C.accent2);

p.addSection({ title: 'Cómo está hecho' });
s = nueva('Cómo está hecho', 'Dos nubes, un solo sistema', '12:30 a 13:20 · OSCAR\n\nGoogle Cloud ejecuta los cuatro servicios en Cloud Run y guarda PostgreSQL en Cloud SQL. AWS guarda los archivos en S3: logos, materiales y entregas.\n\nEs multicloud real, porque cada nube cumple una función dentro del mismo sistema. No guardamos claves de AWS: el servicio de archivos muestra su identidad de Google y AWS le presta un permiso de una hora. Si AWS se cae, no se suben archivos, pero lo demás sigue.\n\nSi se cae la IA, el sistema sigue con las reglas de la Unidad I. También lo practicamos en Kubernetes con los mismos contenedores.');
const dia = fs.readFileSync(path.join(DIA, 'arquitectura-nube.png')), anchoDia = 8.1, altoDia = anchoDia * dia.readUInt32BE(20) / dia.readUInt32BE(16);
s.addImage({ path: path.join(DIA, 'arquitectura-nube.png'), x: 0.6, y: 1.4, w: anchoDia, h: altoDia, altText: 'Arquitectura multicloud: el sistema en Google Cloud y los archivos en Amazon S3' });
[['Google Cloud', 'Cuatro servicios en Cloud Run y la base en Cloud SQL', C.accent1], ['AWS', 'Los archivos de cada colegio, en Amazon S3', C.accent2], ['Sin claves', 'Google se identifica y AWS da un permiso de una hora', C.accent5]].forEach(([a, b, c], i) => { const y = 1.4 + i * 1.9; caja(s, 9.0, y, 3.7, 1.7); t(s, a, { x: 9.2, y: y + 0.18, w: 3.3, h: 0.45, fontSize: 22, bold: true, color: c }); t(s, b, { x: 9.2, y: y + 0.72, w: 3.3, h: 0.8, fontSize: 17 }); });

s = nueva('Cómo está hecho', 'Publicado y comprobado en cada plataforma', '13:20 a 14:00 · OSCAR\n\nEl VPS se publica con Coolify desde GitHub y Google Cloud, con un guion en Cloud Shell. En los dos comprobamos la página, la base de datos y los 535 estudiantes sintéticos.\n\nEl 24 de diciembre conectamos S3: desde Google Cloud guardamos un archivo y lo leímos de vuelta, y sin permiso responde 403. En la captura es multicloud.txt. El tiempo es la mediana de 60 peticiones seguidas, una a la vez: no es una prueba de carga.\n\nSi preguntan qué falta en lo publicado: enviar correos a cualquier dirección (Amazon SES está en modo de prueba), la prueba con varios usuarios y las alertas en el VPS.');
[['VPS con Coolify', 'vps', 'ayni.ruta-practica.com', '114 ms', C.accent4], ['Google Cloud', 'google', 'ayni-642956566479.us-central1.run.app', '292 ms', C.accent1], ['Amazon S3', 'aws', '', '201 y 200', C.accent2]].forEach(([a, img, url, ms, c], i) => { const x = 0.6 + i * 4.12, w = 3.86; caja(s, x, 1.5, w, 5.1);
  t(s, a, { x: x + 0.2, y: 1.65, w: w - 0.4, h: 0.45, fontSize: 22, bold: true, color: c });
  s.addImage({ path: path.join(__dirname, `publicado-${img}.png`), x: x + 0.2, y: 2.2, w: w - 0.4, h: (w - 0.4) / 1.757, altText: `AYNI publicado: ${a}` });
  t(s, url || 'Bucket privado: sin permiso, 403', { x: x + 0.2, y: 4.3, w: w - 0.4, h: 0.55, fontSize: 13, ...(url && { hyperlink: { url: `https://${url}` } }) });
  t(s, ms, { x: x + 0.2, y: 4.95, w: w - 0.4, h: 0.75, fontSize: 40, bold: true, color: c });
  t(s, url ? 'mediana de la ruta de estado' : 'guardar y leer desde Google Cloud', { x: x + 0.2, y: 5.8, w: w - 0.4, h: 0.4, fontSize: 14 }); });

s = nueva('Cómo está hecho', 'La IA acierta más que las reglas, y sabemos dónde falla', '14:00 a 16:00 · JERSON\n\nPregunta de investigación: ¿el modelo identifica mejor que las reglas a quién terminará el bimestre en riesgo? Entrenamos con 2024, elegimos con 2025 y medimos con 2026.\n\nCon la métrica principal, el área de precisión y sensibilidad, el modelo llega a 0,658 y las reglas a 0,465. De cada 100 avisos altos, se confirman 72; con las reglas, 60.\n\nTres límites que decimos nosotros antes de que los pregunten. Uno: los datos son sintéticos. Dos: con estudiantes nuevos baja a 0,592. Tres: probamos conducta y llamadas a Dirección, y no pudimos demostrar que mejoren la predicción. Las mantenemos porque le sirven al tutor.');
s.addChart(p.ChartType.bar, [{ name: 'PR-AUC', labels: ['Reglas (Unidad I)', 'Regresión logística', 'Modelo de AYNI'], values: [0.465, 0.623, 0.658] }], { x: 0.6, y: 1.5, w: 7.2, h: 4.9, barDir: 'bar', catAxisOrientation: 'maxMin', chartColors: [C.accent1], showValue: true, dataLabelFormatCode: '0.000', dataLabelPosition: 'outEnd', dataLabelFontSize: 18, dataLabelFontBold: true, dataLabelColor: C.text1, dataLabelFontFace: '+mn-lt', catAxisLabelFontSize: 16, catAxisLabelColor: C.text1, catAxisLabelFontFace: '+mn-lt', valAxisHidden: true, valAxisMinVal: 0, valAxisMaxVal: 0.8, valGridLine: { style: 'none' }, catGridLine: { style: 'none' }, barGapWidthPct: 60, showLegend: false, showTitle: true, title: 'PR-AUC en 2026: más alto es mejor', titleFontSize: 16, titleColor: C.text1, titleFontFace: '+mn-lt' });
[['72 de 100', 'avisos altos se confirman; con reglas, 60', C.accent1], ['0,592', 'con estudiantes que nunca vio', C.accent2], ['Sin mejora probada', 'al sumar conducta y Dirección', C.accent5]].forEach(([a, b, c], i) => { caja(s, 8.2, 1.5 + i * 1.65, 4.5, 1.45); t(s, a, { x: 8.45, y: 1.65 + i * 1.65, w: 4.1, h: 0.6, fontSize: 28, bold: true, color: c }); t(s, b, { x: 8.45, y: 2.28 + i * 1.65, w: 4.1, h: 0.5, fontSize: 16 }); });
t(s, 'Datos sintéticos: 5 208 evaluaciones de 2026, 539 casos de riesgo.', { x: 0.6, y: 6.5, w: 11, h: 0.3, fontSize: 12, italic: true });

s = nueva('Cómo está hecho', 'Seguro, medido y vigilado', '16:00 a 17:45 · SEBASTIÁN\n\nSeguridad: cada rol entra solo a lo suyo; la IA nunca recibe nombres; los secretos están fuera del código. Mostrar en vivo que el token de un colegio da 401 en otro.\n\nPruebas: decir los números de la diapositiva, que salen de la última corrida.\n\nMonitoreo, en vivo y en la laptop: la IA se apagó a las 14:00, al empezar la diapositiva anterior, porque la alerta tarda cerca de 1 minuto 45 en llegar. Mostrar el correo de la alerta y el panel. Volver a la aplicación y recalcular: sigue funcionando con reglas. Encender la IA.');
const R = fs.existsSync(path.join(__dirname, 'resultados.json')) ? JSON.parse(fs.readFileSync(path.join(__dirname, 'resultados.json'), 'utf8')) : { pruebas: '—', p95: '—', textoP95: '' };
ficha(s, 0.6, 1.6, 3.9, 2.4, '✓', 'Seguridad', 'Roles y ámbitos, HTTPS, secretos fuera del código y colegios separados');
ficha(s, 4.7, 1.6, 3.9, 2.4, '✓', 'Privacidad', 'La IA recibe números, nunca nombres ni documentos', C.accent2);
ficha(s, 8.8, 1.6, 3.9, 2.4, '✓', 'Monitoreo', 'Logs con traza, métricas, panel y alertas por correo', C.accent4);
caja(s, 0.6, 4.3, 5.95, 2.3); t(s, R.pruebas, { x: 0.9, y: 4.5, w: 5.4, h: 1.1, fontSize: 60, bold: true, color: C.accent1 }); t(s, 'pruebas automáticas aprobadas', { x: 0.9, y: 5.75, w: 5.4, h: 0.5, fontSize: 18 });
caja(s, 6.75, 4.3, 5.95, 2.3); t(s, R.p95, { x: 7.05, y: 4.5, w: 5.4, h: 1.1, fontSize: 60, bold: true, color: C.accent2 }); t(s, R.textoP95, { x: 7.05, y: 5.75, w: 5.4, h: 0.7, fontSize: 18 });

s = nueva('Cómo está hecho', 'La base de datos es la mayor parte del costo', '17:45 a 19:00 · OSCAR\n\nEl VPS cuesta 6,49 dólares al mes pagando 24 meses. La versión Cloud, con el uso de una demostración, unos 11,50: la base de datos son 9,37 y guardar 5 GB en AWS cuesta 12 centavos. Son estimaciones con precios de lista, no facturas; hoy usamos créditos de cuenta nueva.\n\nLa migración conservó el código y cambió tres cosas: MySQL por PostgreSQL, el disco por Amazon S3 y el servidor por contenedores. Si algo falla, Cloud Run vuelve a la revisión anterior; en el VPS se publica de nuevo la versión previa.');
s.addChart(p.ChartType.bar, [{ name: 'USD al mes', labels: ['VPS (web)', 'Cloud: Google', 'Cloud: AWS'], values: [6.49, 11.37, 0.12] }], { x: 0.6, y: 1.5, w: 6.0, h: 4.8, barDir: 'bar', catAxisOrientation: 'maxMin', chartColors: [C.accent2], showValue: true, dataLabelFormatCode: '0.00', dataLabelPosition: 'outEnd', dataLabelFontSize: 18, dataLabelFontBold: true, dataLabelColor: C.text1, dataLabelFontFace: '+mn-lt', catAxisLabelFontSize: 16, catAxisLabelColor: C.text1, catAxisLabelFontFace: '+mn-lt', valAxisHidden: true, valAxisMinVal: 0, valAxisMaxVal: 14, valGridLine: { style: 'none' }, catGridLine: { style: 'none' }, barGapWidthPct: 60, showLegend: false, showTitle: true, title: 'USD al mes, precio de lista (23 de diciembre de 2026)', titleFontSize: 16, titleColor: C.text1, titleFontFace: '+mn-lt' });
[['Respaldar', 'Copia completa del VPS antes de publicar'], ['Publicar', 'VPS, Google Cloud y S3, con pasos repetibles'], ['Comprobar', 'Página, base de datos, archivos y permisos'], ['Volver', 'Se publica otra vez la versión anterior']].forEach(([a, b], i) => { const y = 1.5 + i * 1.25; caja(s, 7.0, y, 5.7, 1.05); t(s, a, { x: 7.25, y: y + 0.13, w: 5.2, h: 0.38, fontSize: 20, bold: true, color: C.accent1 }); t(s, b, { x: 7.25, y: y + 0.54, w: 5.2, h: 0.38, fontSize: 16 }); });

s = p.addSlide({ masterName: 'Oscura', sectionTitle: 'Cómo está hecho' });
s.addText('Un tutor avisado a tiempo cambia un bimestre', { placeholder: 'title' });
s.addText('Siguiente paso: un piloto con datos reales, autorizados y anonimizados', { placeholder: 'body' });
s.addImage({ path: path.join(__dirname, 'mascotas.png'), x: 8.3, y: 1.6, w: 4.3, h: 4.3, sizing: { type: 'contain', w: 4.3, h: 4.3 }, altText: 'Piki y Tambo, las mascotas de AYNI' });
s.addNotes('19:00 a 20:00 · JERSON (cierre) y SOFÍA (última frase)\n\nJERSON: Demostramos que el procedimiento funciona: el modelo supera a las reglas con datos sintéticos. Lo que falta es probarlo con datos reales, con autorización de los padres. El artículo deja el protocolo listo para repetirlo sin cambiarlo.\n\nSOFÍA: AYNI no reemplaza al tutor: le devuelve tiempo. Un aula puede empezar hoy, gratis. Gracias.\n\n20:00 FIN.');

const salida = process.argv[2] ?? path.join(__dirname, 'exposicion.pptx');
p.writeFile({ fileName: salida }).then(() => applyTheme(salida, THEME)).then(() => console.log(salida));

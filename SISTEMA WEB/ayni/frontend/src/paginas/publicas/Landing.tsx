import {
  CalendarCheck,
  ChartNoAxesColumn,
  Check,
  ClipboardList,
  FileText,
  Mail,
  MapPin,
  Menu,
  Phone,
  SlidersHorizontal,
  Users,
  X,
  type LucideIcon,
} from 'lucide-react'
import { useEffect, useState } from 'react'
import { Link } from 'react-router'
import logoAyni from '@/assets/logo-ayni.svg'
import { Ilustracion } from '@/components/Ilustracion'
import { LogoColegio } from '@/components/LogoColegio'
import { Button } from '@/components/ui/button'
import { pedir } from '@/lib/api'
import { useT } from '@/lib/idioma'
import { IMG } from '@/lib/imagenes'
import { incluye, miles, type Plan } from '@/lib/plan'
import { usePortal } from '@/lib/portal'
import { cn } from '@/lib/utils'

const REDONDO = 'rounded-full'

// Una sola landing para las dos versiones: en Cloud agrega exploración, piloto y planes
export default function Landing() {
  const { modo } = usePortal()
  const cloud = modo === 'cloud'
  return (
    <div data-tema="estudiante" className="min-h-screen bg-superficie text-texto">
      <Encabezado cloud={cloud} />
      <main>
        <Portada cloud={cloud} />
        <Beneficios cloud={cloud} />
        {cloud && <Piloto />}
        {cloud && <Planes />}
        <PikiYTambo />
        {!cloud && <Contacto />}
      </main>
      <Pie cloud={cloud} />
    </div>
  )
}

function Encabezado({ cloud }: { cloud: boolean }) {
  const t = useT()
  const [abierto, setAbierto] = useState(false)
  const enlaces = [
    ['#descubre', 'Descubre Ayni'],
    ['#beneficios', 'Beneficios'],
    ...(cloud ? [['#planes', 'Planes']] : []),
    ['#piki-y-tambo', 'Piki y Tambo'],
    ['#contacto', 'Contacto'],
  ]
  return (
    <header className="sticky top-0 z-20 border-b border-borde bg-superficie/95 backdrop-blur">
      <div className="mx-auto flex h-18 max-w-6xl items-center justify-between gap-4 px-4 sm:px-6">
        <Link to="/" aria-label="Ayni, inicio">
          <img src={logoAyni} alt="Ayni" width={110} height={53} className="h-11 w-auto" />
        </Link>
        <nav
          id="menu-landing"
          aria-label="Secciones"
          className={cn(
            'absolute inset-x-0 top-full flex-col gap-1 border-b border-borde bg-superficie p-4 font-semibold md:static md:flex md:flex-row md:gap-8 md:border-0 md:p-0',
            abierto ? 'flex' : 'hidden',
          )}
        >
          {enlaces.map(([ancla, texto]) => (
            <a key={ancla} href={ancla} onClick={() => setAbierto(false)} className="py-2 hover:text-accion">
              {t(texto)}
            </a>
          ))}
        </nav>
        <div className="flex items-center gap-2">
          <Button asChild variante="secundario" className={cn(REDONDO, 'border')}>
            <Link to="/ingresar">{t('Ingresar')}</Link>
          </Button>
          <button
            type="button"
            className="grid size-11 cursor-pointer place-items-center rounded-lg md:hidden"
            onClick={() => setAbierto((a) => !a)}
            aria-expanded={abierto}
            aria-controls="menu-landing"
            aria-label={abierto ? 'Cerrar menú' : 'Abrir menú'}
          >
            {abierto ? <X className="size-6" aria-hidden /> : <Menu className="size-6" aria-hidden />}
          </button>
        </div>
      </div>
    </header>
  )
}

function Portada({ cloud }: { cloud: boolean }) {
  const t = useT()
  const portal = usePortal()
  return (
    <section id="descubre" className="relative scroll-mt-20 overflow-hidden pt-10 sm:pt-14">
      <div className="relative z-10 mx-auto flex max-w-5xl flex-col items-center px-4 text-center">
        {!cloud && portal.nombre && (
          <p className="mb-4 flex items-center gap-3 text-lg font-bold">
            <LogoColegio portal={portal} className="size-11" />
            {portal.nombre}
          </p>
        )}
        <h1 className="text-5xl leading-[1.08] font-black tracking-tight sm:text-7xl">
          <span className="palabra-animada block text-accion">{t('Señales claras')}</span>{' '}
          <span className="palabra-animada block text-acento [animation-delay:0.2s]">{t('para acompañar mejor')}</span>
        </h1>
        <p className="mt-4 max-w-2xl text-lg font-semibold">
          Simulacros, asistencia y alertas académicas en un solo portal para tu colegio.
        </p>
        <div className="mt-5 flex flex-wrap justify-center gap-3">
          {cloud ? (
            <>
              <Button asChild className={REDONDO}>
                <Link to="/explorar">Explorar gratis</Link>
              </Button>
              <Button asChild variante="secundario" className={cn(REDONDO, 'border')}>
                <a href="#planes">Ver planes</a>
              </Button>
            </>
          ) : (
            <Button asChild tamano="grande" className={REDONDO}>
              <Link to="/ingresar">{t('Ingresar')}</Link>
            </Button>
          )}
        </div>
      </div>
      <Ilustracion
        imagen={IMG.colinas}
        sizes="100vw"
        loading="eager"
        fetchPriority="high"
        alt="Paisaje de colinas, chacras y casitas andinas"
        className="relative -mt-4 h-auto w-full sm:-mt-40"
      />
    </section>
  )
}

function Titulo({ id, children, detalle }: { id: string; children: string; detalle?: string }) {
  return (
    <div className="text-center">
      <h2 id={id} className="text-3xl font-black text-acento sm:text-4xl">
        {children}
      </h2>
      {detalle && <p className="mt-2 text-lg text-texto-suave">{detalle}</p>}
    </div>
  )
}

const BENEFICIOS: { icono: LucideIcon; titulo: string; texto: string; verde?: boolean }[] = [
  {
    icono: FileText,
    titulo: 'Simulacros con tus reglas',
    texto: 'Carga resultados con su propio puntaje y publica la nota vigesimal por asignatura.',
  },
  {
    icono: CalendarCheck,
    titulo: 'Asistencia con trazabilidad',
    texto: 'Consulta quién registró cada clase, cuándo lo hizo y qué cambió después.',
    verde: true,
  },
  {
    icono: ChartNoAxesColumn,
    titulo: 'Alertas de IA explicables',
    texto: 'Revisa qué señales influyeron en la alerta y registra la decisión del tutor.',
  },
  {
    icono: Users,
    titulo: 'Portal para estudiantes y familias',
    texto: 'Notas, asistencia y actividades se consultan desde la cuenta del estudiante, en casa o en el celular.',
    verde: true,
  },
]

function Beneficios({ cloud }: { cloud: boolean }) {
  return (
    <section id="beneficios" aria-labelledby="titulo-beneficios" className="scroll-mt-20 px-4 py-14 sm:px-6">
      <div className="mx-auto max-w-6xl">
        <Titulo
          id="titulo-beneficios"
          detalle="Organiza el trabajo de coordinación y comparte información clara con docentes y familias."
        >
          Lo que AYNI resuelve en tu colegio
        </Titulo>
        <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {BENEFICIOS.map((b) => (
            <li
              key={b.titulo}
              className={cn('rounded-2xl border border-borde p-5', b.verde ? 'bg-acento/5' : 'bg-marfil/40')}
            >
              <span
                className={cn(
                  'grid size-11 place-items-center rounded-xl',
                  b.verde ? 'bg-acento/12 text-acento' : 'bg-primario-suave text-accion',
                )}
                aria-hidden
              >
                <b.icono className="size-6" />
              </span>
              <h3 className="mt-3 text-lg font-extrabold">{b.titulo}</h3>
              <p className="mt-1 text-texto-suave">{b.texto}</p>
            </li>
          ))}
        </ul>
        <ul className="mt-4 grid gap-4 md:grid-cols-2">
          <li className="rounded-2xl border border-borde bg-acento/6 px-5 py-4">
            <h3 className="font-extrabold">Tu colegio, con su propia identidad</h3>
            <p className="text-texto-suave">
              Personaliza el portal con tu logo, tus datos institucionales y tu idioma.
            </p>
          </li>
          <li className="rounded-2xl border border-borde bg-acento/6 px-5 py-4">
            <h3 className="font-extrabold">{cloud ? 'Operación Cloud administrada' : 'Instalado para tu colegio'}</h3>
            <p className="text-texto-suave">
              {cloud
                ? 'El servicio contempla respaldos, monitoreo y soporte en horario hábil.'
                : 'Funciona en un servidor propio, con respaldos y sin cuotas mensuales de AYNI.'}
            </p>
          </li>
        </ul>
        <p className="mt-4 text-center text-texto-suave">
          AYNI apoya el trabajo académico interno del colegio y complementa su registro oficial en el SIAGIE.
        </p>
      </div>
    </section>
  )
}

function Piloto() {
  const pasos: [LucideIcon, string][] = [
    [SlidersHorizontal, 'Configura las equivalencias de evaluación'],
    [ClipboardList, 'Revisa y publica los resultados'],
    [ChartNoAxesColumn, 'Prioriza casos y registra el seguimiento'],
  ]
  return (
    <section aria-labelledby="titulo-piloto" className="border-y border-borde bg-marfil px-4 py-12 sm:px-6">
      <div className="mx-auto grid max-w-6xl items-center gap-8 md:grid-cols-[minmax(0,1.4fr)_minmax(0,1fr)]">
        <div>
          <h2 id="titulo-piloto" className="text-3xl font-black text-acento">
            Prueba AYNI con tu propio simulacro
          </h2>
          <p className="mt-2 max-w-xl text-lg text-texto-suave">
            Piloto de 30 días en un grado. Configuramos tus equivalencias y medimos el tiempo de publicación, las
            correcciones y la demora de los avisos de asistencia.
          </p>
          <Button asChild variante="secundario" className={cn(REDONDO, 'mt-4 border')}>
            <Link to="/contacto?tipo=piloto">Solicitar piloto</Link>
          </Button>
        </div>
        <ul className="flex flex-col gap-2">
          {pasos.map(([Icono, texto]) => (
            <li
              key={texto}
              className="flex items-center gap-3 rounded-xl border border-borde bg-superficie px-4 py-3 font-bold"
            >
              <Icono className="size-5 text-accion" aria-hidden /> {texto}
            </li>
          ))}
        </ul>
      </div>
    </section>
  )
}

function Planes() {
  const [planes, setPlanes] = useState<Plan[] | null>(null)
  const [fallo, setFallo] = useState(false)
  useEffect(() => {
    pedir<{ planes: Plan[] }>('/nube/planes')
      .then((r) => setPlanes(r.planes))
      .catch(() => setFallo(true))
  }, [])
  const gratis = planes?.find((p) => p.codigo === 'gratis')

  return (
    <section id="planes" aria-labelledby="titulo-planes" className="scroll-mt-20 bg-fondo px-4 py-14 sm:px-6">
      <div className="mx-auto max-w-6xl">
        <Titulo
          id="titulo-planes"
          detalle="Precio mensual por institución con IGV. Elige según tu matrícula y volumen de uso."
        >
          Planes Cloud para tu colegio
        </Titulo>
        <div className="mt-8 flex flex-wrap items-center justify-between gap-4 rounded-2xl border border-borde bg-acento/8 p-5">
          <div>
            <h3 className="text-xl font-extrabold">Exploración gratis · S/ 0</h3>
            <p className="text-texto-suave">
              Empieza sin tarjeta con 1 salón y hasta {gratis?.estudiantes ?? 40} estudiantes. Contrata un plan para
              crear otro salón o ampliar el cupo.
            </p>
          </div>
          <Button asChild className={cn(REDONDO, 'bg-acento hover:bg-acento/90')}>
            <Link to="/explorar">Explorar gratis</Link>
          </Button>
        </div>
        {fallo && (
          <p role="alert" className="mt-6 text-center font-semibold text-peligro">
            No pudimos cargar los planes. Recarga la página en unos minutos.
          </p>
        )}
        <ul className="mt-4 grid min-h-80 gap-4 lg:grid-cols-3">
          {planes
            ?.filter((p) => p.codigo !== 'gratis')
            .map((p) => {
              const destacado = p.codigo === 'academico'
              return (
                <li
                  key={p.codigo}
                  className={cn(
                    'flex flex-col rounded-2xl border bg-superficie p-6',
                    destacado ? 'border-2 border-accion bg-marfil' : 'border-borde',
                  )}
                >
                  <p
                    className={cn(
                      'self-start text-sm',
                      destacado
                        ? 'rounded-full bg-primario-suave px-2.5 py-1 font-bold text-accion-hover'
                        : 'text-texto-suave',
                    )}
                  >
                    {p.publico}
                  </p>
                  <h3 className="mt-1 text-2xl font-extrabold">{p.nombre}</h3>
                  <p className="mt-1">
                    <span className="text-4xl font-black text-acento">S/ {miles(p.precio)}</span>{' '}
                    <span className="text-texto-suave">/ mes</span>
                  </p>
                  <ul className="mt-4 mb-6 flex flex-1 flex-col gap-2">
                    {incluye(p).map((x) => (
                      <li key={x} className="flex gap-2.5">
                        <Check className="mt-1 size-4 shrink-0 text-acento" aria-hidden /> {x}
                      </li>
                    ))}
                  </ul>
                  <Button
                    asChild
                    variante={destacado ? 'principal' : 'secundario'}
                    className={cn(REDONDO, !destacado && 'border')}
                  >
                    <Link to={`/comprar/${p.codigo}`}>Contratar plan {p.nombre}</Link>
                  </Button>
                </li>
              )
            })}
        </ul>
        <p className="mt-5 text-center text-texto-suave">
          Todos incluyen gestión académica, simulacros, portal del estudiante, identidad institucional, alertas
          revisables y soporte en horario hábil.
          <br />
          Cada evaluación exitosa de riesgo por estudiante y corte usa una predicción.
        </p>
        <p className="mt-4 rounded-xl border border-borde bg-marfil px-4 py-3">
          <strong>Renovación mensual.</strong> Si tu plan vence, tendrás 40 días calendario para renovar o exportar tus
          datos en modo de solo lectura. Al terminar el plazo comienza su eliminación definitiva.
        </p>
      </div>
    </section>
  )
}

function PikiYTambo() {
  return (
    <section id="piki-y-tambo" aria-labelledby="titulo-piki" className="scroll-mt-20 px-4 py-10 sm:px-6">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-8">
        <div>
          <h2 id="titulo-piki" className="text-3xl font-black text-acento">
            Conoce a Piki y Tambo
          </h2>
          <p className="mt-2 text-lg text-texto-suave">
            Son los personajes de AYNI que acompañan a estudiantes y docentes en el portal.
          </p>
        </div>
        <ul className="flex gap-10 pr-6 text-center font-bold text-acento">
          <li>
            <Ilustracion imagen={IMG.piki} sizes="130px" alt="" className="h-32 w-auto" />
            <p>Piki</p>
          </li>
          <li>
            <Ilustracion imagen={IMG.tambo} sizes="130px" alt="" className="h-32 w-auto" />
            <p>Tambo</p>
          </li>
        </ul>
      </div>
    </section>
  )
}

/** Versión web: los datos que el colegio puso en su configuración institucional */
function Contacto() {
  const t = useT()
  const p = usePortal()
  const datos = [
    [MapPin, 'Dirección', p.direccion],
    [Phone, 'Teléfono', p.telefono],
    [Mail, 'Correo', p.correo],
  ] as const
  return (
    <section id="contacto" aria-labelledby="titulo-contacto" className="scroll-mt-20 bg-fondo px-4 py-14 sm:px-6">
      <div className="mx-auto max-w-4xl">
        <Titulo id="titulo-contacto">{t('Contacto')}</Titulo>
        <div className="mt-8 rounded-2xl border border-borde bg-superficie p-6">
          <h3 className="flex items-center gap-3 text-xl font-extrabold">
            <LogoColegio portal={p} className="size-12" /> {p.nombre ?? 'Tu colegio'}
          </h3>
          {p.mision && (
            <p className="mt-4 text-texto-suave">
              <strong className="text-texto">{t('Misión')}.</strong> {p.mision}
            </p>
          )}
          <dl className="mt-4 grid gap-4 sm:grid-cols-3">
            {datos.map(([Icono, etiqueta, valor]) => (
              <div key={etiqueta} className="flex gap-2">
                <Icono className="mt-0.5 size-5 shrink-0 text-primario" aria-hidden />
                <div className="min-w-0">
                  <dt className="font-bold">{t(etiqueta)}</dt>
                  <dd className="break-words text-texto-suave">{valor ?? '—'}</dd>
                </div>
              </div>
            ))}
          </dl>
        </div>
      </div>
    </section>
  )
}

function Pie({ cloud }: { cloud: boolean }) {
  const { nombre } = usePortal()
  return (
    <footer id={cloud ? 'contacto' : undefined} className="bg-[#234f3f] px-4 py-8 text-white sm:px-6">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-5">
        <div>
          <p className="text-xl font-extrabold">Ayni</p>
          <p>
            Gestión académica y acompañamiento escolar{cloud || !nombre ? ' · Nuevo Chimbote, Perú' : ` · ${nombre}`}
          </p>
          <p className="mt-1 text-sm text-white/80">
            Proyecto académico del Grupo 02 · Aplicaciones en la Nube · Universidad Nacional del Santa
          </p>
        </div>
        {cloud && (
          <div className="flex items-center gap-5">
            <a href="#beneficios" className="hover:underline">
              Beneficios
            </a>
            <a href="#planes" className="hover:underline">
              Planes
            </a>
            <Button asChild className={cn(REDONDO, 'bg-white text-[#234f3f] hover:bg-white/90')}>
              <Link to="/contacto?tipo=demo">Agendar una demo</Link>
            </Button>
          </div>
        )}
      </div>
    </footer>
  )
}

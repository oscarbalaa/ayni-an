import { CalendarClock, Check, Clock, CreditCard, Download, Info, Lock, Trash2, type LucideIcon } from 'lucide-react'
import { useState } from 'react'
import { Link, Navigate } from 'react-router'
import { useAvisos } from '@/components/ui/avisos-contexto'
import { BarraUso } from '@/components/ui/barra-uso'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Insignia } from '@/components/ui/insignia'
import { Miga } from '@/components/ui/miga'
import { descargar, type ErrorApi } from '@/lib/api'
import { dia, diaHora, miles, useMiPlan, type MiPlan, type Plan as TipoPlan } from '@/lib/plan'
import { usePortal } from '@/lib/portal'
import { cn } from '@/lib/utils'

const GB = 1024 ** 3
const decimal = (n: number) => n.toLocaleString('es', { maximumFractionDigits: n < 1 ? 2 : 1 })

// Planes y suscripción (pantallas 05, 11 y 17). Solo en la versión Cloud.
export default function Plan() {
  const { modo } = usePortal()
  const { data, isPending, isError, error, refetch } = useMiPlan(modo === 'cloud')
  if (modo !== 'cloud') return <Navigate to="/admin" replace />
  if (isPending) return <Esqueleto className="mx-auto h-[36rem] max-w-7xl" />
  if (isError)
    return (
      <EstadoVacio
        titulo="No se pudo cargar tu plan"
        descripcion={error.message}
        accion={<Button onClick={() => refetch()}>Reintentar</Button>}
      />
    )
  const vencido = data.suscripcion.estado === 'VENCIDO'
  return (
    <div className="mx-auto flex max-w-7xl flex-col gap-5">
      {vencido ? <Vencido datos={data} /> : <Vigente datos={data} />}
      <Comparacion datos={data} />
      <div className="text-texto-suave">
        <p>
          Todos incluyen gestión académica, portal del estudiante, simulacros, alertas revisables y soporte en horario
          hábil.
        </p>
        <p>
          Cada evaluación exitosa por estudiante y corte cuenta como una predicción. Abrir una alerta guardada no
          consume cupo.
        </p>
      </div>
      {!vencido && (
        <Card className="flex flex-wrap items-center justify-between gap-4">
          <div>
            <h2 className="text-lg font-extrabold">Tus datos son de tu colegio</h2>
            <p className="text-texto-suave">Descarga todo en archivos CSV cuando lo necesites.</p>
          </div>
          <Exportar />
        </Card>
      )}
    </div>
  )
}

function Exportar({ principal = false }: { principal?: boolean }) {
  const { codigo } = usePortal()
  const [ocupado, setOcupado] = useState(false)
  const avisos = useAvisos()
  return (
    <Button
      variante={principal ? 'principal' : 'secundario'}
      disabled={ocupado}
      onClick={async () => {
        setOcupado(true)
        await descargar('/admin/plan/exportar', `ayni-${codigo}.zip`)
          .then(() => avisos.exito('Descargamos los datos de tu colegio.'))
          .catch((e: ErrorApi) => avisos.error(e.message))
        setOcupado(false)
      }}
    >
      <Download className="size-4" aria-hidden /> {ocupado ? 'Preparando…' : 'Exportar datos'}
    </Button>
  )
}

function Vigente({ datos: { suscripcion: s, uso } }: { datos: MiPlan }) {
  const p = s.plan
  const gratis = p.plan === 'gratis'
  const barras: [string, number, number, string][] = [
    ...(p.aulas !== null
      ? [['Salones', uso.aulas, p.aulas, `${uso.aulas} de ${p.aulas}`] as [string, number, number, string]]
      : []),
    ['Estudiantes activos', uso.estudiantes, p.estudiantes, `${miles(uso.estudiantes)} / ${miles(p.estudiantes)}`],
    ['Archivos', uso.bytes / GB, Number(p.gb), `${decimal(uso.bytes / GB)} / ${decimal(Number(p.gb))} GB`],
    ['Predicciones', uso.predicciones, p.predicciones, `${miles(uso.predicciones)} / ${miles(p.predicciones)}`],
  ]
  const lleno = barras.some(([, usado, total]) => usado >= total)
  return (
    <>
      <header>
        <Miga pasos={['Administración', 'Suscripción']} />
        <h1 className="text-3xl font-black sm:text-4xl">Planes y suscripción</h1>
        <p className="mt-1 text-lg text-texto-suave">
          {gratis
            ? `Tu espacio gratuito admite un salón con un máximo de ${p.estudiantes} estudiantes.`
            : 'Compara los planes Cloud y elige la capacidad que necesita tu institución.'}
        </p>
      </header>
      <Card className="grid gap-5 lg:grid-cols-[minmax(0,1fr)_minmax(0,2fr)]">
        <div>
          <h2 className="text-2xl font-extrabold">{p.plan_nombre}</h2>
          <p className="text-texto-suave">
            Plan actual{s.vence_en ? ` · Vigente hasta el ${dia(s.vence_en)}` : ' · Sin vencimiento'}
          </p>
        </div>
        <div className="grid gap-4 sm:grid-cols-2">
          {barras.map(([etiqueta, usado, total, texto]) => (
            <BarraUso key={etiqueta} etiqueta={etiqueta} usado={usado} total={total} texto={texto} />
          ))}
        </div>
      </Card>
      {lleno && (
        <Card className="flex flex-wrap items-center gap-4 bg-marfil" role="status">
          <span className="grid size-12 place-items-center rounded-xl bg-aviso/12 text-aviso">
            <Lock className="size-6" aria-hidden />
          </span>
          <div className="min-w-0 flex-1 basis-72">
            <h2 className="text-lg font-extrabold">Amplía tu espacio</h2>
            <p className="text-texto-suave">
              Llegaste a un límite de tu plan. Puedes seguir usando lo que ya registraste; para agregar más, elige un
              plan mayor.
            </p>
          </div>
          <Button asChild>
            <a href="#comparar">
              <CreditCard className="size-4" aria-hidden /> Ver planes Cloud
            </a>
          </Button>
        </Card>
      )}
    </>
  )
}

function Vencido({ datos: { suscripcion: s } }: { datos: MiPlan }) {
  const fechas: [LucideIcon, string, string | null][] = [
    [CalendarClock, 'Plan vencido', s.vence_en],
    [Download, 'Último día para renovar o descargar', s.ultimo_dia_en],
    [Trash2, 'Inicio de la eliminación definitiva', s.eliminacion_en],
  ]
  return (
    <>
      <header>
        <Miga pasos={['Administración', 'Planes y suscripción']} />
        <h1 className="text-3xl font-black sm:text-4xl">Tu plan venció</h1>
        <p className="mt-1 text-lg text-texto-suave">
          Todavía puedes consultar y exportar los datos de tu colegio durante el periodo de conservación.
        </p>
      </header>
      <p className="flex gap-3 rounded-xl bg-maiz/25 p-4 text-aviso" role="alert">
        <Clock className="mt-0.5 size-5 shrink-0" aria-hidden />
        <span>
          <strong>Acceso de solo lectura durante 40 días calendario</strong>
          <br />
          Puedes renovar para recuperar la edición. Si no renuevas, exporta los datos de tu colegio antes de la fecha
          indicada.
        </span>
      </p>
      <div className="grid items-start gap-5 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
        <Card>
          <h2 className="text-xl font-extrabold">Conservación del espacio</h2>
          <p className="text-sm text-texto-suave">Hora de Perú</p>
          <ul className="my-3 divide-y divide-borde">
            {fechas.map(([Icono, titulo, fecha]) => (
              <li key={titulo} className="flex items-center gap-3 py-3">
                <span className="grid size-10 place-items-center rounded-xl bg-maiz/25 text-aviso">
                  <Icono className="size-5" aria-hidden />
                </span>
                <span>
                  <strong className="block">{titulo}</strong>
                  <span className="text-texto-suave">{fecha ? diaHora(fecha) : '—'}</span>
                </span>
              </li>
            ))}
          </ul>
          <div className="flex flex-wrap gap-2">
            <Button asChild>
              <Link to={`/comprar/${s.plan.plan === 'gratis' ? 'esencial' : s.plan.plan}`}>
                <CreditCard className="size-4" aria-hidden /> Renovar plan
              </Link>
            </Button>
            <Exportar />
          </div>
        </Card>
        <div className="flex flex-col gap-5">
          <Card>
            <h2 className="text-xl font-extrabold">Acceso del administrador</h2>
            <p className="text-sm text-texto-suave">Plan {s.plan.plan_nombre} vencido</p>
            <ul className="my-3 flex flex-col gap-2">
              {['Consultar registros existentes', 'Exportar datos del colegio', 'Renovar el plan desde AYNI'].map(
                (x) => (
                  <li key={x} className="flex gap-2.5">
                    <Check className="mt-1 size-4 shrink-0 text-exito" aria-hidden /> {x}
                  </li>
                ),
              )}
            </ul>
            <p className="text-sm text-texto-suave">
              Durante este periodo se pausan los cambios, los registros nuevos y las predicciones de IA.
            </p>
          </Card>
          <Card>
            <h2 className="flex items-center gap-3 text-xl font-extrabold">
              <Trash2 className="size-6 text-peligro" aria-hidden /> Qué pasa al terminar el plazo
            </h2>
            <p className="mt-2 text-texto-suave">
              Se cierra el acceso y comienza la eliminación definitiva. Enviaremos recordatorios 7 días y 1 día antes, y
              una confirmación al concluir.
            </p>
          </Card>
        </div>
      </div>
    </>
  )
}

function Comparacion({ datos: { planes, suscripcion: s, uso } }: { datos: MiPlan }) {
  const pagos = planes.filter((p) => p.codigo !== 'gratis')
  const orden = planes.findIndex((p) => p.codigo === s.plan.plan)
  const filas: [string, (p: TipoPlan) => string][] = [
    ['Estudiantes activos', (p) => `Hasta ${miles(p.estudiantes)}`],
    ['Almacenamiento de archivos', (p) => `${Number(p.gb)} GB`],
    ['Predicciones de IA al mes', (p) => miles(p.predicciones)],
    ['Acompañamiento', (p) => p.acompanamiento],
  ]
  const fondo = (p: TipoPlan) => p.codigo === s.plan.plan && 'bg-primario-suave/50'

  const accion = (p: TipoPlan) => {
    if (uso.estudiantes > p.estudiantes || uso.bytes / GB > Number(p.gb))
      return (
        <Button variante="secundario" className="w-full border" disabled>
          Supera el cupo del plan
        </Button>
      )
    const actual = p.codigo === s.plan.plan
    const mejora = planes.indexOf(p) > orden
    return (
      <Button asChild variante={mejora ? 'principal' : 'secundario'} className={cn('w-full', !mejora && 'border')}>
        <Link to={`/comprar/${p.codigo}`} aria-label={`${actual ? 'Renovar' : 'Cambiar a'} plan ${p.nombre}`}>
          {actual ? 'Renovar plan' : mejora ? 'Mejorar plan' : 'Cambiar de plan'}
        </Link>
      </Button>
    )
  }

  return (
    <Card id="comparar" className="scroll-mt-20 overflow-x-auto p-0 sm:p-0">
      <table className="w-full min-w-3xl text-left">
        <caption className="sr-only">Comparación de los planes Cloud</caption>
        <thead>
          <tr className="align-bottom">
            <th scope="col" className="w-1/4 p-4 align-top">
              Incluido por institución
              <span className="block text-sm font-bold text-texto-suave">Precio final con IGV</span>
            </th>
            {pagos.map((p) => (
              <th key={p.codigo} scope="col" className={cn('w-1/4 p-4', fondo(p))}>
                {p.codigo === s.plan.plan && <Insignia tono="exito">Plan actual</Insignia>}
                <span className="block text-xl font-extrabold">{p.nombre}</span>
                <span className="text-3xl font-black text-primario-oscuro">S/ {miles(p.precio)}</span>{' '}
                <span className="font-normal text-texto-suave">/ mes</span>
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {filas.map(([titulo, valor]) => (
            <tr key={titulo} className="border-b border-borde">
              <th scope="row" className="p-4">
                {titulo}
              </th>
              {pagos.map((p) => (
                <td key={p.codigo} className={cn('p-4', fondo(p))}>
                  {valor(p)}
                </td>
              ))}
            </tr>
          ))}
          <tr>
            <th scope="row" className="p-4">
              Suscripción
            </th>
            {pagos.map((p) => (
              <td key={p.codigo} className={cn('p-4', fondo(p))}>
                {accion(p)}
              </td>
            ))}
          </tr>
        </tbody>
      </table>
      <p className="flex gap-2 border-t border-borde p-4 text-sm text-texto-suave">
        <Info className="mt-0.5 size-4 shrink-0" aria-hidden /> Renovar el mismo plan antes de que venza suma 30 días.
        Al cambiar de plan, los 30 días empiezan ese día.
      </p>
    </Card>
  )
}

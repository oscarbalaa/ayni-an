import { CreditCard, FlaskConical, Lock } from 'lucide-react'
import { useState } from 'react'
import { Navigate, useNavigate, useParams, Link } from 'react-router'
import { useAvisos } from '@/components/ui/avisos-contexto'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Insignia } from '@/components/ui/insignia'
import { Selector } from '@/components/ui/selector'
import { enviar, type ErrorApi } from '@/lib/api'
import { clienteDatos } from '@/lib/cliente-datos'
import { ProveedorDatos } from '@/lib/datos'
import { soles, useCompra, type Compra } from '@/lib/plan'
import { Dato } from './Marco'

// Pasarela simulada (pantalla 13): ilustra el paso de pago sin pedir ni guardar datos de tarjeta
export default function Pago() {
  return (
    <ProveedorDatos>
      <div data-tema="docente" className="min-h-screen bg-[#eef4f4] text-texto">
        <header className="border-b border-borde bg-superficie">
          <div className="mx-auto flex h-20 max-w-6xl items-center gap-3 px-4 sm:px-6">
            <span className="text-2xl font-black">Pasarela de prueba</span>
            <Insignia>Vista referencial de Izipay</Insignia>
          </div>
        </header>
        <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6">
          <Contenido />
        </main>
      </div>
    </ProveedorDatos>
  )
}

function Contenido() {
  const { clave = '' } = useParams()
  const { data, isPending, isError } = useCompra(clave)
  const [resultado, setResultado] = useState('aprobado')
  const [ocupado, setOcupado] = useState(false)
  const avisos = useAvisos()
  const navegar = useNavigate()
  if (isPending) return <Esqueleto className="h-96" />
  if (isError)
    return (
      <EstadoVacio
        titulo="No encontramos ese pedido"
        accion={
          <Button asChild>
            <Link to="/">Volver a AYNI</Link>
          </Button>
        }
      />
    )
  if (data.estado === 'PAGADA') return <Navigate to={`/pedido/${clave}`} replace />

  const pagar = async () => {
    setOcupado(true)
    try {
      const compra = await enviar<Compra>(`/nube/compras/${clave}/pago-simulado`, { resultado })
      clienteDatos.setQueryData(['compra', clave], compra)
      navegar(`/pedido/${clave}`)
    } catch (e) {
      avisos.error((e as ErrorApi).message)
      setOcupado(false)
    }
  }

  return (
    <>
      <Link to={`/pedido/${clave}`} className="font-bold text-accion hover:underline">
        Regresar a AYNI
      </Link>
      <h1 className="mt-2 text-3xl font-black sm:text-4xl">Completa tu pago</h1>
      <p className="mt-1 text-lg text-texto-suave">Formulario ilustrativo del paso de pago con tarjeta.</p>
      <div className="mt-6 grid items-start gap-6 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
        <Card className="flex flex-col gap-4">
          <div className="flex items-center gap-3">
            <span className="grid size-11 place-items-center rounded-xl bg-primario-suave text-accion">
              <CreditCard className="size-6" aria-hidden />
            </span>
            <div>
              <h2 className="text-xl font-extrabold">Pagar con tarjeta</h2>
              <p className="text-sm text-texto-suave">
                Los campos están bloqueados: aquí no se escribe ninguna tarjeta.
              </p>
            </div>
          </div>
          <div className="grid gap-3 sm:grid-cols-2" aria-hidden>
            {[
              ['Número de tarjeta', '•••• •••• •••• ••••', 'sm:col-span-2'],
              ['Vencimiento', 'MM/AA', ''],
              ['Código de seguridad', '•••', ''],
            ].map(([etiqueta, muestra, clase]) => (
              <div key={etiqueta} className={clase}>
                <p className="mb-1.5 font-bold">{etiqueta}</p>
                <p className="h-12 rounded-xl border border-borde bg-texto/4 px-4 py-3 text-texto-suave">{muestra}</p>
              </div>
            ))}
          </div>
          <div className="rounded-xl border border-aviso/30 bg-aviso/8 p-4">
            <p className="mb-3 flex gap-2">
              <FlaskConical className="mt-0.5 size-5 shrink-0 text-aviso" aria-hidden />
              <span>
                <strong>Simulación académica.</strong> Elige qué respondería la pasarela. No se cobra dinero.
              </span>
            </p>
            <Selector
              etiqueta="Respuesta de la pasarela"
              value={resultado}
              onChange={(e) => setResultado(e.target.value)}
              opciones={[
                { valor: 'aprobado', texto: 'Pago aprobado' },
                { valor: 'pendiente', texto: 'Pago en verificación' },
                { valor: 'rechazado', texto: 'Pago rechazado' },
              ]}
            />
          </div>
          <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
            <Button asChild variante="secundario">
              <Link to={`/pedido/${clave}`}>Cancelar y volver a AYNI</Link>
            </Button>
            <Button onClick={pagar} disabled={ocupado}>
              <Lock className="size-4" aria-hidden /> {ocupado ? 'Procesando…' : `Pagar ${soles(data.importe)}`}
            </Button>
          </div>
        </Card>
        <Card>
          <div className="flex items-center justify-between border-b border-borde pb-3">
            <h2 className="text-xl font-extrabold">Detalle de compra</h2>
            <Insignia tono="primario">PEN</Insignia>
          </div>
          <dl className="my-3">
            <Dato etiqueta="Comercio">AYNI</Dato>
            <Dato etiqueta="Pedido">{data.pedido}</Dato>
            <Dato etiqueta="Concepto">Plan {data.plan_nombre} · 1 mes</Dato>
          </dl>
          <p className="border-t border-borde pt-3 text-texto-suave">Total con IGV</p>
          <p className="text-4xl font-black text-primario-oscuro">{soles(data.importe)}</p>
        </Card>
      </div>
    </>
  )
}

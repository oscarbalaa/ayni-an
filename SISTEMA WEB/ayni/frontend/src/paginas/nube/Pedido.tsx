import { Check, Clock, Info, Mail, TriangleAlert } from 'lucide-react'
import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router'
import { useAvisos } from '@/components/ui/avisos-contexto'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Insignia } from '@/components/ui/insignia'
import { enviar, type ErrorApi } from '@/lib/api'
import { clienteDatos } from '@/lib/cliente-datos'
import { ProveedorDatos } from '@/lib/datos'
import { dia, soles, useCompra, type Compra } from '@/lib/plan'
import { Dato, Marco } from './Marco'

// Estado del pago (pantalla 14) y pago confirmado con la invitación (pantalla 15)
export default function Pedido() {
  return (
    <ProveedorDatos>
      <Contenido />
    </ProveedorDatos>
  )
}

function Contenido() {
  const { clave = '' } = useParams()
  const { data, isPending, isError, refetch, isFetching } = useCompra(clave)
  if (isPending)
    return (
      <Marco titulo="Tu pedido" paso={2}>
        <Esqueleto className="h-80" />
      </Marco>
    )
  if (isError)
    return (
      <Marco titulo="Tu pedido">
        <EstadoVacio titulo="No encontramos ese pedido" descripcion="Revisa el enlace o crea un pedido nuevo." />
      </Marco>
    )
  return data.estado === 'PAGADA' ? (
    <Confirmado compra={data} />
  ) : (
    <PorConfirmar compra={data} consultar={() => refetch()} consultando={isFetching} />
  )
}

function PorConfirmar({
  compra: c,
  consultar,
  consultando,
}: {
  compra: Compra
  consultar: () => void
  consultando: boolean
}) {
  const rechazado = c.estado === 'RECHAZADA'
  const pendiente = c.estado === 'PENDIENTE'
  return (
    <Marco
      paso={2}
      titulo="Estado del pago"
      detalle="AYNI habilita el plan después de confirmar el pago con la pasarela."
    >
      <Card className="max-w-2xl">
        <span
          className={`grid size-14 place-items-center rounded-xl ${rechazado ? 'bg-peligro/10 text-peligro' : 'bg-aviso/12 text-aviso'}`}
        >
          {rechazado ? <TriangleAlert className="size-7" aria-hidden /> : <Clock className="size-7" aria-hidden />}
        </span>
        <div role="status">
          <h2 className="mt-3 flex flex-wrap items-center gap-3 text-2xl font-extrabold">
            {rechazado
              ? 'El pago no se aprobó'
              : pendiente
                ? 'Estamos confirmando tu pago'
                : 'Tu pedido espera el pago'}
            <Insignia tono={rechazado ? 'peligro' : 'aviso'}>{rechazado ? 'No aprobado' : 'Pendiente'}</Insignia>
          </h2>
          <p className="mt-1 text-texto-suave">
            {rechazado
              ? `La pasarela no confirmó el cobro para este pedido.${c.renovacion ? ' Tu plan actual se mantiene.' : ''}`
              : pendiente
                ? 'Tu pedido está en verificación. Puedes cerrar esta página y volver con el mismo enlace.'
                : 'Todavía no se inició el pago. Puedes completarlo cuando quieras.'}
          </p>
        </div>
        <dl className="my-4 border-t border-borde pt-3">
          <Dato etiqueta="Pedido">{c.pedido}</Dato>
          <Dato etiqueta="Importe">{soles(c.importe)}</Dato>
          <Dato etiqueta="Correo de contacto">{c.correo}</Dato>
        </dl>
        {rechazado && (
          <p className="mb-4 flex gap-2 rounded-xl bg-primario-suave p-4">
            <Info className="mt-0.5 size-5 shrink-0 text-accion" aria-hidden />
            <span>
              <strong>Puedes volver a intentarlo.</strong> Consulta primero el estado del pedido si tu banco muestra un
              cargo.
            </span>
          </p>
        )}
        <div className="flex flex-wrap gap-2">
          <Button variante={pendiente ? 'principal' : 'secundario'} onClick={consultar} disabled={consultando}>
            {consultando ? 'Consultando…' : 'Consultar estado'}
          </Button>
          <Button asChild variante={pendiente ? 'secundario' : 'principal'}>
            <Link to={`/pago/${c.clave}`}>{rechazado ? 'Reintentar el pago' : 'Ir a la pasarela'}</Link>
          </Button>
        </div>
        {pendiente && (
          <p className="mt-3 text-sm text-texto-suave">Espera la confirmación antes de iniciar otro pago.</p>
        )}
      </Card>
    </Marco>
  )
}

function Confirmado({ compra: c }: { compra: Compra }) {
  const avisos = useAvisos()
  const [ocupado, setOcupado] = useState(false)
  // El plan nuevo ya rige: se vuelve a pedir al entrar al panel
  useEffect(() => {
    if (c.renovacion) void clienteDatos.invalidateQueries({ queryKey: ['mi-plan'] })
  }, [c.renovacion])

  const reenviar = async () => {
    setOcupado(true)
    try {
      avisos.exito((await enviar<{ mensaje: string }>(`/nube/compras/${c.clave}/invitacion`)).mensaje)
    } catch (e) {
      avisos.error((e as ErrorApi).message)
    }
    setOcupado(false)
  }

  return (
    <Marco
      paso={3}
      titulo="Pago confirmado"
      detalle={
        c.renovacion
          ? `Tu plan ${c.plan_nombre} está vigente.`
          : c.por_aprobar
            ? 'Recibimos tu solicitud. Al aceptarla, recibirás el enlace para activar el acceso de administrador.'
            : `Tu plan ${c.plan_nombre} está habilitado. Revisa tu correo para activar el acceso de administrador.`
      }
    >
      <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
        <Card>
          <span className="grid size-14 place-items-center rounded-xl bg-exito/10 text-exito">
            <Check className="size-7" aria-hidden />
          </span>
          <h2 className="mt-3 flex flex-wrap items-center gap-3 text-2xl font-extrabold">
            Plan {c.plan_nombre} <Insignia tono="exito">Pago confirmado</Insignia>
          </h2>
          <dl className="my-4 border-t border-borde pt-3">
            <Dato etiqueta="Pedido">{c.pedido}</Dato>
            <Dato etiqueta="Importe (simulado)">{soles(c.importe)} con IGV</Dato>
            {c.vigencia_desde && c.vigencia_hasta && (
              <Dato etiqueta="Vigencia">
                Del {dia(c.vigencia_desde)} al {dia(c.vigencia_hasta)}
              </Dato>
            )}
            <Dato etiqueta="Renovación">Manual</Dato>
          </dl>
          {c.renovacion ? (
            <Button asChild>
              <Link to="/admin/plan">Volver a mi plan</Link>
            </Button>
          ) : (
            <>
              <p className="flex gap-3 rounded-xl bg-exito/8 p-4 text-exito">
                <Mail className="mt-0.5 size-5 shrink-0" aria-hidden />
                <span className="min-w-0 break-words">
                  <strong>{c.por_aprobar ? 'Solicitud en revisión' : 'Invitación enviada'}</strong>
                  <br />
                  {c.correo}
                </span>
              </p>
              <Button variante="secundario" className="mt-4" onClick={reenviar} disabled={ocupado}>
                {ocupado ? 'Enviando…' : c.por_aprobar ? 'Reenviar solicitud' : 'Reenviar invitación'}
              </Button>
            </>
          )}
        </Card>
        {!c.renovacion && (
          <Card>
            <h2 className="text-xl font-extrabold">Activa tu acceso a AYNI</h2>
            <p className="mt-2 text-texto-suave">
              Hola, {c.administrador.split(' ')[0]}. {c.por_aprobar ? 'Cuando aceptemos tu solicitud, abre' : 'Abre'} el
              correo y pulsa el enlace para crear tu contraseña. Tu usuario es tu correo institucional y tu acceso tiene
              el rol Administrador.
            </p>
            <p className="mt-3 text-sm text-texto-suave">Enlace personal de un solo uso. Vence en 24 horas.</p>
          </Card>
        )}
      </div>
    </Marco>
  )
}

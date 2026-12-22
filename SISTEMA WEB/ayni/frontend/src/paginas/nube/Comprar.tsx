import { zodResolver } from '@hookform/resolvers/zod'
import { Building2, Check, Lock } from 'lucide-react'
import { useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link, Navigate, useNavigate, useParams } from 'react-router'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Card } from '@/components/ui/card'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Selector } from '@/components/ui/selector'
import { enviar } from '@/lib/api'
import { marcarErrores } from '@/lib/formularios'
import { incluye, soles, usePlanes, type Compra, type Plan } from '@/lib/plan'
import { useSesion } from '@/lib/sesion-contexto'
import { esquemaCompra, type DatosCompra } from '@/lib/validaciones'
import { AvisoFormulario } from '../publicas/PantallaAcceso'
import { Acepto } from './Acepto'
import { Dato, Marco } from './Marco'

// Compra del plan (pantalla 12). Con sesión de administrador renueva o mejora el plan de su colegio.
export default function Comprar() {
  const { plan = '' } = useParams()
  const { usuario, verificando } = useSesion()
  const renueva = usuario?.acceso === 'admin'
  if (!['esencial', 'academico', 'institucional'].includes(plan)) return <Navigate to="/#planes" replace />
  const nombre = { esencial: 'Esencial', academico: 'Académico', institucional: 'Institucional' }[plan]
  return (
    <Marco
      paso={1}
      titulo={`Contratar el plan ${nombre}`}
      detalle="Confirma los datos de tu colegio antes de ir a la pasarela."
      volver={renueva ? { a: '/admin/plan', texto: 'Volver a planes' } : { a: '/#planes', texto: 'Volver a planes' }}
    >
      {verificando ? <Esqueleto className="h-96" /> : <Formulario codigo={plan} renueva={renueva} />}
    </Marco>
  )
}

function Formulario({ codigo, renueva }: { codigo: string; renueva: boolean }) {
  const { data, isPending, isError, refetch } = usePlanes()
  const navegar = useNavigate()
  const [aviso, setAviso] = useState<string | null>(null)
  const {
    register,
    handleSubmit,
    setError,
    control,
    formState: { errors, isSubmitting },
  } = useForm<DatosCompra>({
    resolver: zodResolver(esquemaCompra(renueva)),
    defaultValues: { institucion: '', administrador: '', correo: '', comprobante: 'FACTURA', ruc: '', acepto: false },
  })
  const factura = useWatch({ control, name: 'comprobante' }) === 'FACTURA'

  if (isPending) return <Esqueleto className="h-96" />
  const plan = data?.find((p) => p.codigo === codigo)
  if (isError || !plan)
    return (
      <EstadoVacio titulo="No se pudo cargar el plan" accion={<Button onClick={() => refetch()}>Reintentar</Button>} />
    )

  const guardar = handleSubmit(async (d) => {
    setAviso(null)
    const pago = { plan: codigo, comprobante: d.comprobante, ruc: factura ? d.ruc : null, acepto: d.acepto }
    try {
      const compra = await enviar<Compra>(
        renueva ? '/admin/plan/compra' : '/nube/compras',
        renueva ? pago : { ...pago, institucion: d.institucion, administrador: d.administrador, correo: d.correo },
      )
      navegar(`/pago/${compra.clave}`)
    } catch (e) {
      setAviso(marcarErrores(e, setError, Object.keys(d)))
    }
  })

  return (
    <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
      <Card>
        <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
          <div className="flex items-center gap-3">
            <span className="grid size-11 shrink-0 place-items-center rounded-xl bg-primario-suave text-accion">
              <Building2 className="size-6" aria-hidden />
            </span>
            <div>
              <h2 className="text-xl font-extrabold">
                {renueva ? 'Datos del comprobante' : 'Datos de la institución'}
              </h2>
              <p className="text-sm text-texto-suave">
                {renueva
                  ? 'El plan se aplicará al colegio de tu sesión.'
                  : 'Usaremos este correo para confirmar el pedido y enviar el acceso.'}
              </p>
            </div>
          </div>
          {aviso && <AvisoFormulario>{aviso}</AvisoFormulario>}
          {!renueva && (
            <>
              <Campo
                etiqueta="Nombre de la institución"
                maxLength={150}
                autoComplete="organization"
                error={errors.institucion?.message}
                {...register('institucion')}
              />
              <Campo
                etiqueta="Nombre del administrador"
                maxLength={100}
                autoComplete="name"
                error={errors.administrador?.message}
                {...register('administrador')}
              />
              <Campo
                etiqueta="Correo institucional"
                type="email"
                maxLength={60}
                autoComplete="email"
                error={errors.correo?.message}
                {...register('correo')}
              />
            </>
          )}
          <div className="grid gap-4 sm:grid-cols-2">
            <Selector
              etiqueta="Comprobante"
              opciones={[
                { valor: 'FACTURA', texto: 'Factura' },
                { valor: 'BOLETA', texto: 'Boleta' },
              ]}
              {...register('comprobante')}
            />
            {factura && (
              <Campo
                etiqueta="RUC para la factura"
                placeholder="Escribe los 11 dígitos"
                inputMode="numeric"
                maxLength={11}
                filtro={(v) => v.replace(/\D/g, '')}
                error={errors.ruc?.message}
                {...register('ruc')}
              />
            )}
          </div>
          <Acepto error={errors.acepto?.message} {...register('acepto')} />
          <Button type="submit" disabled={isSubmitting} className="self-end">
            <Lock className="size-4" aria-hidden /> {isSubmitting ? 'Creando el pedido…' : 'Continuar al pago'}
          </Button>
        </form>
      </Card>
      <Resumen plan={plan} renueva={renueva} />
    </div>
  )
}

function Resumen({ plan, renueva }: { plan: Plan; renueva: boolean }) {
  return (
    <div className="flex flex-col gap-4">
      <Card>
        <div className="flex items-baseline justify-between gap-3 border-b border-borde pb-3">
          <h2 className="text-xl font-extrabold">Resumen del plan</h2>
          <Link to={renueva ? '/admin/plan' : '/#planes'} className="font-semibold text-accion hover:underline">
            Cambiar plan
          </Link>
        </div>
        <h3 className="mt-3 text-lg font-extrabold">{plan.nombre}</h3>
        <p>
          <span className="text-4xl font-black text-primario-oscuro">{soles(plan.precio)}</span>{' '}
          <span className="text-texto-suave">/ mes</span>
        </p>
        <ul className="my-4 flex flex-col gap-1.5">
          {incluye(plan).map((x) => (
            <li key={x} className="flex gap-2.5">
              <Check className="mt-1 size-4 shrink-0 text-exito" aria-hidden /> {x}
            </li>
          ))}
        </ul>
        <dl className="border-t border-borde pt-3">
          <Dato etiqueta="Periodicidad">Mensual</Dato>
          <Dato etiqueta="Renovación">Manual</Dato>
          <Dato etiqueta="Total con IGV">{soles(plan.precio)}</Dato>
        </dl>
        <p className="mt-2 text-sm text-texto-suave">Un periodo de servicio. Puedes renovar desde tu cuenta.</p>
      </Card>
      <p className="flex gap-3 rounded-xl bg-primario-suave p-4">
        <Lock className="mt-0.5 size-5 shrink-0 text-accion" aria-hidden />
        <span>
          <strong className="text-primario-oscuro">Pago de demostración.</strong> La pasarela es una simulación
          académica: no pide datos de tarjeta ni cobra dinero.
        </span>
      </p>
    </div>
  )
}

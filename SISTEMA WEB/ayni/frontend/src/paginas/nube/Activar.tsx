import { zodResolver } from '@hookform/resolvers/zod'
import { CircleCheck } from 'lucide-react'
import { useEffect, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link, useSearchParams } from 'react-router'
import { RequisitosContrasena } from '@/components/RequisitosContrasena'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Cargando } from '@/components/ui/estados'
import { enviar, type ErrorApi } from '@/lib/api'
import { elegirColegio } from '@/lib/portal'
import { recordado } from '@/lib/sesion'
import { esquemaActivar, type DatosNuevaContrasena } from '@/lib/validaciones'
import { AvisoFormulario, PantallaAcceso } from '../publicas/PantallaAcceso'

type Invitacion = { institucion: string; administrador: string; correo: string; plan: string }

// Crea tu contraseña (pantalla 16): crea el espacio del colegio con su administrador
export default function Activar() {
  const [parametros] = useSearchParams()
  const token = parametros.get('token') ?? ''
  const [invitacion, setInvitacion] = useState<Invitacion | null>(null)
  const [invalido, setInvalido] = useState(token.length < 20)
  const [aviso, setAviso] = useState<string | null>(null)
  const [codigo, setCodigo] = useState<string | null>(null)
  const {
    register,
    handleSubmit,
    setError,
    control,
    formState: { errors, isSubmitting },
  } = useForm<DatosNuevaContrasena>({
    resolver: zodResolver(esquemaActivar),
    defaultValues: { contrasena: '', confirmacion: '' },
  })
  const nueva = useWatch({ control, name: 'contrasena' })

  useEffect(() => {
    if (token.length < 20) return
    enviar<Invitacion>('/nube/invitaciones/ver', { token })
      .then(setInvitacion)
      .catch((e: ErrorApi) => (e.estado === 410 || e.estado === 422 ? setInvalido(true) : setAviso(e.message)))
  }, [token])

  const guardar = handleSubmit(async (d) => {
    setAviso(null)
    try {
      const r = await enviar<{ codigo: string; usuario: string }>('/nube/invitaciones/activar', {
        token,
        contrasena: d.contrasena,
        contrasena_confirmation: d.confirmacion,
      })
      recordado.guardar('admin', r.usuario)
      await elegirColegio(r.codigo).catch(() => null)
      setCodigo(r.codigo)
    } catch (e) {
      const error = e as ErrorApi
      if (error.errores.contrasena) setError('contrasena', { message: error.errores.contrasena[0] })
      else if (error.estado === 410) setInvalido(true)
      else setAviso(error.message)
    }
  })

  const otroEnlace = async () => {
    try {
      setAviso((await enviar<{ mensaje: string }>('/nube/invitaciones/reenviar', { token })).mensaje)
    } catch (e) {
      setAviso((e as ErrorApi).message)
    }
  }

  if (codigo)
    return (
      <PantallaAcceso rol="admin" titulo="Tu espacio está listo" volver={null}>
        <div className="flex flex-col items-center gap-4 text-center">
          <CircleCheck className="size-14 text-exito" aria-hidden />
          <p role="status" className="text-lg">
            El código de tu colegio es <strong data-testid="codigo-colegio">{codigo}</strong>. Compártelo con tus
            docentes y estudiantes: lo escribirán al ingresar.
          </p>
          <Button asChild tamano="grande" className="w-full">
            <Link to="/ingresar/administracion">Ingresar</Link>
          </Button>
        </div>
      </PantallaAcceso>
    )
  if (invalido)
    return (
      <PantallaAcceso rol="admin" titulo="El enlace ya no sirve" subtitulo="Se usó antes o pasaron más de 24 horas.">
        <div className="flex flex-col gap-4">
          {aviso && <AvisoFormulario tono="exito">{aviso}</AvisoFormulario>}
          {token.length >= 20 && (
            <Button tamano="grande" onClick={otroEnlace}>
              Solicitar nuevo enlace
            </Button>
          )}
        </div>
      </PantallaAcceso>
    )
  if (!invitacion)
    return (
      <PantallaAcceso rol="admin" titulo="Crea tu contraseña">
        {aviso ? <AvisoFormulario>{aviso}</AvisoFormulario> : <Cargando texto="Revisando tu enlace…" />}
      </PantallaAcceso>
    )
  return (
    <PantallaAcceso
      rol="admin"
      titulo="Crea tu contraseña"
      subtitulo={`${invitacion.institucion} · Plan ${invitacion.plan}`}
    >
      <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
        {aviso && <AvisoFormulario>{aviso}</AvisoFormulario>}
        <Campo etiqueta="Tu usuario" value={invitacion.correo} readOnly autoComplete="username" />
        <Campo
          etiqueta="Nueva contraseña"
          type="password"
          maxLength={64}
          autoComplete="new-password"
          error={errors.contrasena?.message}
          {...register('contrasena')}
        />
        <RequisitosContrasena rol="admin" minimo={12} valor={nueva} />
        <Campo
          etiqueta="Repite la contraseña"
          type="password"
          maxLength={64}
          autoComplete="new-password"
          error={errors.confirmacion?.message}
          {...register('confirmacion')}
        />
        <Button type="submit" tamano="grande" disabled={isSubmitting}>
          {isSubmitting ? 'Preparando tu espacio…' : 'Activar mi acceso'}
        </Button>
      </form>
    </PantallaAcceso>
  )
}

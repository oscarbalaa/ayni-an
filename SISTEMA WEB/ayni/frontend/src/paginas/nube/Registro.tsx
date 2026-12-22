import { zodResolver } from '@hookform/resolvers/zod'
import { Check, MailCheck } from 'lucide-react'
import { useState } from 'react'
import { useForm } from 'react-hook-form'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Card } from '@/components/ui/card'
import { enviar } from '@/lib/api'
import { marcarErrores } from '@/lib/formularios'
import { esquemaRegistro, type DatosRegistro } from '@/lib/validaciones'
import { AvisoFormulario } from '../publicas/PantallaAcceso'
import { Acepto } from './Acepto'
import { Marco } from './Marco'

// Exploración gratis (pantalla 10): el enlace para crear la contraseña llega al correo
export default function Registro() {
  const [enviado, setEnviado] = useState<string | null>(null)
  const [aviso, setAviso] = useState<string | null>(null)
  const {
    register,
    handleSubmit,
    setError,
    formState: { errors, isSubmitting },
  } = useForm<DatosRegistro>({
    resolver: zodResolver(esquemaRegistro),
    defaultValues: { institucion: '', administrador: '', correo: '', acepto: false },
  })
  const guardar = handleSubmit(async (d) => {
    setAviso(null)
    try {
      await enviar('/nube/registros', d)
      setEnviado(d.correo)
    } catch (e) {
      setAviso(marcarErrores(e, setError, Object.keys(d)))
    }
  })

  return (
    <Marco
      titulo="Explora AYNI gratis"
      detalle="Crea el espacio de tu colegio con un salón y hasta 40 estudiantes. No necesitas tarjeta."
      volver={{ a: '/', texto: 'Volver al inicio' }}
    >
      <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
        <Card>
          {enviado ? (
            <div role="status" className="flex flex-col items-start gap-3">
              <span className="grid size-14 place-items-center rounded-xl bg-exito/10 text-exito">
                <MailCheck className="size-7" aria-hidden />
              </span>
              <h2 className="text-2xl font-extrabold">Revisa tu correo</h2>
              <p className="text-texto-suave">
                Enviamos un enlace a <strong className="text-texto">{enviado}</strong> para verificar tu correo y crear
                tu contraseña. Vence en 24 horas y sirve una sola vez.
              </p>
              <Button variante="secundario" onClick={() => setEnviado(null)}>
                Usar otro correo
              </Button>
            </div>
          ) : (
            <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
              {aviso && <AvisoFormulario>{aviso}</AvisoFormulario>}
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
                ayuda="Será tu usuario de administrador."
                error={errors.correo?.message}
                {...register('correo')}
              />
              <Acepto error={errors.acepto?.message} {...register('acepto')} />
              <Button type="submit" tamano="grande" disabled={isSubmitting}>
                {isSubmitting ? 'Enviando…' : 'Enviarme el enlace de acceso'}
              </Button>
            </form>
          )}
        </Card>
        <Card className="bg-exito/6">
          <h2 className="text-xl font-extrabold">Tu espacio incluye</h2>
          <ul className="mt-3 flex flex-col gap-2">
            {[
              '1 salón y hasta 40 estudiantes',
              'Notas, simulacros y asistencia',
              '40 predicciones de IA al mes',
              'Logo, datos e idioma de tu colegio',
            ].map((x) => (
              <li key={x} className="flex gap-2.5">
                <Check className="mt-1 size-4 shrink-0 text-exito" aria-hidden /> {x}
              </li>
            ))}
          </ul>
          <p className="mt-4 text-sm text-texto-suave">
            Si luego contratas un plan, conservas el mismo acceso y todo lo que registraste.
          </p>
        </Card>
      </div>
    </Marco>
  )
}
